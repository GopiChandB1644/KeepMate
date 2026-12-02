package com.keepremind.alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.util.Log
import androidx.core.content.ContextCompat

class KeepRemindAlarmReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "KeepRemindAlarmReceiver"
        const val ACTION_TRIGGER_ALARM = "com.keepremind.alarm.ACTION_TRIGGER_ALARM"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        Log.d(TAG, "KeepRemindAlarmReceiver received action: $action")

        if (action != ACTION_TRIGGER_ALARM) return

        val alarmId = intent.getIntExtra(KeepRemindAlarmService.EXTRA_ALARM_ID, 0)
        if (alarmId == 0) {
            Log.e(TAG, "Received alarm trigger with invalid ID 0")
            return
        }

        val storage = KeepRemindAlarmStorage(context)
        val storedAlarm = storage.getAlarm(alarmId)
        if (storedAlarm == null) {
            Log.w(TAG, "Alarm with ID $alarmId is not active in storage (cancelled, deleted, or completed). Skipping.")
            return
        }

        val now = System.currentTimeMillis()
        val validatedAlarm = KeepRemindAlarmScheduler.validateAlarmForTriggerOrRecovery(
            context = context,
            alarm = storedAlarm,
            checkDateMillis = now
        )
        if (validatedAlarm == null) {
            Log.w(TAG, "Alarm ID $alarmId (${storedAlarm.medicineId}) failed active/course bounds check. Cancelling and skipping.")
            KeepRemindAlarmScheduler.cancelAlarm(context, alarmId)
            return
        }

        Log.d(TAG, "Alarm validated for medicine: ${validatedAlarm.medicineName} (${validatedAlarm.medicineId}) at ${validatedAlarm.doseTime}")

        // 1. Acquire short wake lock to guarantee service starts safely
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val wakeLock = pm?.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "KeepRemind:ReceiverWakeLock"
        )
        wakeLock?.acquire(30 * 1000L)

        // 2. Schedule next valid occurrence if recurring, or remove one-off/completed alarm
        if (!validatedAlarm.isSnooze && !validatedAlarm.isOneShot) {
            scheduleNextOccurrence(context, validatedAlarm, storage, now)
        } else {
            storage.removeAlarm(validatedAlarm.id)
        }

        // 3. Start foreground alarm service
        val serviceIntent = Intent(context, KeepRemindAlarmService::class.java).apply {
            this.action = KeepRemindAlarmService.ACTION_START_ALARM
            putExtra(KeepRemindAlarmService.EXTRA_ALARM_ID, validatedAlarm.id)
            putExtra(KeepRemindAlarmService.EXTRA_MEDICINE_ID, validatedAlarm.medicineId)
            putExtra(KeepRemindAlarmService.EXTRA_MEDICINE_NAME, validatedAlarm.medicineName)
            putExtra(KeepRemindAlarmService.EXTRA_DOSAGE, validatedAlarm.dosage)
            putExtra(KeepRemindAlarmService.EXTRA_MEAL_INSTRUCTION, validatedAlarm.mealInstruction)
            putExtra(KeepRemindAlarmService.EXTRA_DOSE_TIME, validatedAlarm.doseTime)
            putExtra(KeepRemindAlarmService.EXTRA_SNOOZE_MINUTES, validatedAlarm.snoozeMinutes)
            putExtra(KeepRemindAlarmService.EXTRA_MAX_DURATION_MINUTES, validatedAlarm.maxDurationMinutes)
            putExtra(KeepRemindAlarmService.EXTRA_VIBRATION, validatedAlarm.vibrationEnabled)
            putExtra(KeepRemindAlarmService.EXTRA_SOUND_URI, validatedAlarm.soundUri)
            putExtra(KeepRemindAlarmService.EXTRA_ALARM_KIND, validatedAlarm.alarmKind)
            putExtra(KeepRemindAlarmService.EXTRA_PHONE_NUMBER, validatedAlarm.phoneNumber ?: "")
        }

        try {
            ContextCompat.startForegroundService(context, serviceIntent)
            Log.d(TAG, "Dispatched startForegroundService for alarm ID ${validatedAlarm.id}")
        } catch (e: Exception) {
            Log.e(TAG, "Error starting KeepRemindAlarmService", e)
        } finally {
            if (wakeLock?.isHeld == true) {
                wakeLock.release()
            }
        }
    }

    private fun scheduleNextOccurrence(
        context: Context,
        alarm: KeepRemindAlarmModel,
        storage: KeepRemindAlarmStorage,
        nowMillis: Long
    ) {
        try {
            // Ensure we look strictly after the current trigger minute so today doesn't re-match
            val searchAfter = maxOf(nowMillis, alarm.triggerTimestamp) + 60_000L
            val nextTimestamp = KeepRemindAlarmScheduler.computeNextValidTriggerTimestamp(alarm, searchAfter)
            if (nextTimestamp == null) {
                storage.removeAlarm(alarm.id)
                Log.d(TAG, "Course ended or no next valid date for alarm ID ${alarm.id}; removed from storage.")
                return
            }
            val updatedAlarm = alarm.copy(triggerTimestamp = nextTimestamp)
            storage.saveAlarm(updatedAlarm)
            KeepRemindAlarmScheduler.scheduleWithAlarmManager(context, updatedAlarm)
            Log.d(TAG, "Re-scheduled recurring alarm ID ${alarm.id} for timestamp $nextTimestamp")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to re-schedule next occurrence for alarm ${alarm.id}", e)
        }
    }
}
