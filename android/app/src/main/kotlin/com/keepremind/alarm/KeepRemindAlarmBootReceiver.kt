package com.keepremind.alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class KeepRemindAlarmBootReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "KeepRemindAlarmBootReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        Log.d(TAG, "KeepRemindAlarmBootReceiver received action: $action")

        val validActions = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED",
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON"
        )

        if (action !in validActions) {
            return
        }

        val storage = KeepRemindAlarmStorage(context)
        val allAlarms = storage.getAllAlarms()
        Log.d(TAG, "System event recovery triggered ($action): ${allAlarms.size} stored alarm(s) found")

        val now = System.currentTimeMillis()
        var recoveredCount = 0
        val isTimeOrTzChange = action == Intent.ACTION_TIMEZONE_CHANGED || action == Intent.ACTION_TIME_CHANGED

        for (alarm in allAlarms) {
            try {
                if (alarm.isOneShot) {
                    if (alarm.triggerTimestamp > now) {
                        KeepRemindAlarmScheduler.scheduleWithAlarmManager(context, alarm)
                        recoveredCount++
                    } else {
                        storage.removeAlarm(alarm.id)
                        Log.d(TAG, "Discarded expired one-shot/snooze alarm ID ${alarm.id}")
                    }
                    continue
                }

                // Sync against SQLite (source of truth) to purge deleted/inactive/completed alarms
                val synced = KeepRemindAlarmScheduler.syncAlarmBoundsFromDatabase(context, alarm)
                if (synced == null) {
                    KeepRemindAlarmScheduler.cancelAlarm(context, alarm.id)
                    Log.d(TAG, "Purged inactive/deleted alarm ID ${alarm.id} during recovery")
                    continue
                }

                if (synced.isSnooze) {
                    if (synced.triggerTimestamp > now) {
                        KeepRemindAlarmScheduler.scheduleWithAlarmManager(context, synced)
                        recoveredCount++
                    } else {
                        storage.removeAlarm(synced.id)
                    }
                    continue
                }

                if (isTimeOrTzChange || synced.triggerTimestamp <= now) {
                    val nextTimestamp = KeepRemindAlarmScheduler.computeNextValidTriggerTimestamp(synced, now)
                    if (nextTimestamp == null) {
                        KeepRemindAlarmScheduler.cancelAlarm(context, synced.id)
                        Log.d(TAG, "Course ended for alarm ID ${synced.id}; purged during recovery")
                    } else {
                        val updated = synced.copy(triggerTimestamp = nextTimestamp)
                        storage.saveAlarm(updated)
                        KeepRemindAlarmScheduler.scheduleWithAlarmManager(context, updated)
                        recoveredCount++
                        Log.d(TAG, "Recovered/recalculated alarm ID ${synced.id} for $nextTimestamp")
                    }
                } else {
                    storage.saveAlarm(synced)
                    KeepRemindAlarmScheduler.scheduleWithAlarmManager(context, synced)
                    recoveredCount++
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error recovering alarm ID ${alarm.id}", e)
            }
        }

        Log.d(TAG, "System event recovery complete: $recoveredCount alarm(s) successfully processed.")
    }
}
