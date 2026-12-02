package com.keepremind.alarm

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteDatabaseLockedException
import android.net.Uri
import android.os.Build
import android.util.Log
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

object KeepRemindAlarmScheduler {
    private const val TAG = "KeepRemindAlarmScheduler"

    fun computeSnoozeAlarmId(alarmId: Int): Int {
        return (alarmId.hashCode() + 77777).let { if (it < 0) -it else it }
    }

    fun scheduleAlarm(
        context: Context,
        alarm: KeepRemindAlarmModel
    ): Boolean {
        return try {
            val storage = KeepRemindAlarmStorage(context)
            // Cancel existing alarm with the same ID if any
            cancelAlarm(context, alarm.id)

            // Persist model in native storage
            storage.saveAlarm(alarm)

            // Register with AlarmManager
            scheduleWithAlarmManager(context, alarm)
            Log.d(TAG, "Successfully scheduled exact Alarm Mode reminder ID ${alarm.id} for ${alarm.medicineName} at ${alarm.triggerTimestamp}")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to schedule alarm ID ${alarm.id}", e)
            false
        }
    }

    fun openDialpad(context: Context, rawPhoneNumber: String): Boolean {
        val sanitized = rawPhoneNumber.trim().replace(Regex("[\\s()-]+"), "")
        if (sanitized.isEmpty()) return false
        return try {
            val dialIntent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:${Uri.encode(sanitized)}")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(dialIntent)
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to open dialpad for number", e)
            false
        }
    }

    fun scheduleSnooze(
        context: Context,
        alarmId: Int,
        medicineId: String,
        medicineName: String,
        dosage: String,
        mealInstruction: String,
        doseTime: String,
        snoozeMinutes: Int,
        alarmKind: String = "medicine",
        phoneNumber: String? = null
    ): Boolean {
        return try {
            val snoozeAlarmId = computeSnoozeAlarmId(alarmId)
            val triggerTimestamp = System.currentTimeMillis() + (snoozeMinutes * 60 * 1000L)

            val snoozeAlarm = KeepRemindAlarmModel(
                id = snoozeAlarmId,
                medicineId = medicineId,
                medicineName = medicineName,
                dosage = dosage,
                mealInstruction = mealInstruction,
                doseTime = doseTime,
                triggerTimestamp = triggerTimestamp,
                snoozeMinutes = snoozeMinutes,
                isSnooze = true,
                isOneShot = true,
                alarmKind = alarmKind,
                phoneNumber = phoneNumber
            )

            scheduleAlarm(context, snoozeAlarm)
            Log.d(TAG, "Successfully scheduled Snooze Alarm for $medicineName in $snoozeMinutes mins (ID: $snoozeAlarmId)")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to schedule snooze alarm", e)
            false
        }
    }

    fun scheduleWithAlarmManager(context: Context, alarm: KeepRemindAlarmModel) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, KeepRemindAlarmReceiver::class.java).apply {
            action = KeepRemindAlarmReceiver.ACTION_TRIGGER_ALARM
            putExtra(KeepRemindAlarmService.EXTRA_ALARM_ID, alarm.id)
            putExtra(KeepRemindAlarmService.EXTRA_MEDICINE_ID, alarm.medicineId)
            putExtra(KeepRemindAlarmService.EXTRA_MEDICINE_NAME, alarm.medicineName)
            putExtra(KeepRemindAlarmService.EXTRA_DOSAGE, alarm.dosage)
            putExtra(KeepRemindAlarmService.EXTRA_MEAL_INSTRUCTION, alarm.mealInstruction)
            putExtra(KeepRemindAlarmService.EXTRA_DOSE_TIME, alarm.doseTime)
            putExtra(KeepRemindAlarmService.EXTRA_SNOOZE_MINUTES, alarm.snoozeMinutes)
            putExtra(KeepRemindAlarmService.EXTRA_MAX_DURATION_MINUTES, alarm.maxDurationMinutes)
            putExtra(KeepRemindAlarmService.EXTRA_VIBRATION, alarm.vibrationEnabled)
            putExtra(KeepRemindAlarmService.EXTRA_SOUND_URI, alarm.soundUri)
            putExtra(KeepRemindAlarmService.EXTRA_ALARM_KIND, alarm.alarmKind)
            putExtra(KeepRemindAlarmService.EXTRA_PHONE_NUMBER, alarm.phoneNumber ?: "")
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            alarm.id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val canExact = canScheduleExactAlarms(context)
        if (canExact) {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                alarm.triggerTimestamp,
                pendingIntent
            )
            Log.d(TAG, "AlarmManager.setExactAndAllowWhileIdle registered for timestamp ${alarm.triggerTimestamp}")
        } else {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                alarm.triggerTimestamp,
                pendingIntent
            )
            Log.w(TAG, "Exact alarms not allowed, fallback to setAndAllowWhileIdle used for timestamp ${alarm.triggerTimestamp}")
        }
    }

    fun cancelAlarm(context: Context, id: Int) {
        cancelSinglePendingIntent(context, id)
        if (id != computeSnoozeAlarmId(id)) {
            cancelSinglePendingIntent(context, computeSnoozeAlarmId(id))
        }
    }

    private fun cancelSinglePendingIntent(context: Context, id: Int) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val intent = Intent(context, KeepRemindAlarmReceiver::class.java).apply {
                action = KeepRemindAlarmReceiver.ACTION_TRIGGER_ALARM
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pendingIntent != null && alarmManager != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
            KeepRemindAlarmStorage(context).removeAlarm(id)
            Log.d(TAG, "Cancelled alarm ID $id")
        } catch (e: Exception) {
            Log.e(TAG, "Error cancelling alarm ID $id", e)
        }
    }

    fun cancelAlarmsForMedicine(context: Context, medicineId: String) {
        val storage = KeepRemindAlarmStorage(context)
        val alarms = storage.getAllAlarms().filter { it.medicineId == medicineId }
        for (alarm in alarms) {
            cancelAlarm(context, alarm.id)
        }
        storage.removeAlarmsForMedicine(medicineId)
        Log.d(TAG, "Cancelled all native alarms for medicineId $medicineId")
    }

    fun cancelAllAlarms(context: Context) {
        val storage = KeepRemindAlarmStorage(context)
        val alarms = storage.getAllAlarms()
        for (alarm in alarms) {
            cancelAlarm(context, alarm.id)
        }
        Log.d(TAG, "Cancelled all active alarms from system")
    }

    /**
     * Validates an alarm against both SQLite (source of truth) and its own date/day bounds.
     * Returns an updated model synced with SQLite bounds if valid, or null if the medicine
     * was deleted, deactivated, completed (past endDate), or the schedule was removed/disabled.
     */
    fun validateAlarmForTriggerOrRecovery(
        context: Context,
        alarm: KeepRemindAlarmModel,
        checkDateMillis: Long
    ): KeepRemindAlarmModel? {
        if (alarm.isOneShot) {
            return alarm
        }

        var syncedAlarm = syncAlarmBoundsFromDatabase(context, alarm) ?: return null

        val dateFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val checkDateStr = dateFormat.format(Date(checkDateMillis))

        val endDate = syncedAlarm.endDate
        if (!endDate.isNullOrEmpty() && checkDateStr > endDate) {
            Log.d(TAG, "Alarm ID ${alarm.id} past endDate ($endDate vs $checkDateStr)")
            return null
        }

        val startDate = syncedAlarm.startDate
        if (!startDate.isNullOrEmpty() && checkDateStr < startDate) {
            Log.d(TAG, "Alarm ID ${alarm.id} before startDate ($startDate vs $checkDateStr)")
            return null
        }

        if (!syncedAlarm.isSnooze) {
            val allowedDays = parseAllowedDays(syncedAlarm.daysOfWeek)
            val cal = Calendar.getInstance().apply { timeInMillis = checkDateMillis }
            val isoDay = calendarDayToIsoWeekday(cal.get(Calendar.DAY_OF_WEEK))
            if (isoDay !in allowedDays) {
                Log.d(TAG, "Alarm ID ${alarm.id} not scheduled for ISO weekday $isoDay (allowed: $allowedDays)")
                return null
            }
        }

        return syncedAlarm
    }

    /**
     * Syncs active/deleted/date bounds from keepremind.sqlite if available.
     * Fails closed (returns null) if SQLite database is missing or confirms the
     * medicine/schedule is inactive, deleted, or absent — preventing orphaned
     * alarms from ringing after uninstall/reinstall or data reset.
     */
    fun syncAlarmBoundsFromDatabase(
        context: Context,
        alarm: KeepRemindAlarmModel
    ): KeepRemindAlarmModel? {
        if (alarm.isOneShot) return alarm

        val dbFile = findDatabaseFile(context)
        if (dbFile == null) {
            Log.w(TAG, "keepremind.sqlite not found on disk. Invalidating recurring alarm ${alarm.id} for safety.")
            return null
        }
        var db: SQLiteDatabase? = null
        try {
            db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READONLY)
            return if (alarm.alarmKind == "call") {
                syncCallAlarmBounds(db, alarm)
            } else {
                syncMedicineAlarmBounds(db, alarm)
            }
        } catch (e: SQLiteDatabaseLockedException) {
            Log.w(TAG, "SQLite temporarily locked for alarm ${alarm.id}, keeping stored bounds: ${e.message}")
            return alarm
        } catch (e: Exception) {
            Log.w(TAG, "Could not verify alarm ${alarm.id} in SQLite, invalidating for safety: ${e.message}")
            return null
        } finally {
            try {
                db?.close()
            } catch (_: Exception) {}
        }
    }

    private fun syncCallAlarmBounds(
        db: SQLiteDatabase,
        alarm: KeepRemindAlarmModel
    ): KeepRemindAlarmModel? {
        db.rawQuery(
            "SELECT is_active, deleted_at, schedule_type, scheduled_date, days_of_week, phone_number FROM call_reminders WHERE id = ?",
            arrayOf(alarm.medicineId)
        ).use { cursor ->
            if (!cursor.moveToFirst()) {
                Log.w(TAG, "CallReminder ${alarm.medicineId} not found in SQLite. Invalidating alarm ${alarm.id}.")
                return null
            }
            val isActive = cursor.getInt(0) == 1
            val deletedAt = if (cursor.isNull(1)) null else cursor.getString(1)
            val scheduleType = if (cursor.isNull(2)) "daily" else cursor.getString(2)
            val scheduledDate = if (cursor.isNull(3)) null else cursor.getString(3)?.takeIf { it.isNotEmpty() }
            val daysOfWeek = if (cursor.isNull(4)) alarm.daysOfWeek else (cursor.getString(4)?.takeIf { it.isNotEmpty() } ?: alarm.daysOfWeek)
            val phoneNumber = if (cursor.isNull(5)) alarm.phoneNumber else (cursor.getString(5)?.takeIf { it.isNotEmpty() } ?: alarm.phoneNumber)

            if (!isActive || !deletedAt.isNullOrEmpty()) {
                Log.w(TAG, "CallReminder ${alarm.medicineId} is inactive/deleted. Invalidating alarm ${alarm.id}.")
                return null
            }

            return if (scheduleType == "one_time") {
                if (scheduledDate == null) return null
                alarm.copy(
                    startDate = scheduledDate,
                    endDate = scheduledDate,
                    daysOfWeek = "1,2,3,4,5,6,7",
                    phoneNumber = phoneNumber
                )
            } else {
                alarm.copy(
                    startDate = null,
                    endDate = null,
                    daysOfWeek = daysOfWeek,
                    phoneNumber = phoneNumber
                )
            }
        }
    }

    private fun syncMedicineAlarmBounds(
        db: SQLiteDatabase,
        alarm: KeepRemindAlarmModel
    ): KeepRemindAlarmModel? {
        db.rawQuery(
            "SELECT is_active, deleted_at, start_date, end_date FROM medicines WHERE id = ?",
            arrayOf(alarm.medicineId)
        ).use { cursor ->
            if (!cursor.moveToFirst()) {
                Log.w(TAG, "Medicine ${alarm.medicineId} not found in SQLite. Invalidating alarm ${alarm.id}.")
                return null
            }
            val isActive = cursor.getInt(0) == 1
            val deletedAt = if (cursor.isNull(1)) null else cursor.getString(1)
            val dbStartDate = if (cursor.isNull(2)) null else cursor.getString(2)?.takeIf { it.isNotEmpty() }
            val dbEndDate = if (cursor.isNull(3)) null else cursor.getString(3)?.takeIf { it.isNotEmpty() }

            if (!isActive || !deletedAt.isNullOrEmpty()) {
                Log.w(TAG, "Medicine ${alarm.medicineId} is inactive/deleted (isActive=$isActive, deletedAt=$deletedAt). Invalidating alarm ${alarm.id}.")
                return null
            }

            var updatedDays = alarm.daysOfWeek
            if (!alarm.isSnooze) {
                db.rawQuery(
                    "SELECT reminder_enabled, days_of_week FROM medicine_schedules WHERE medicine_id = ? AND dose_time = ?",
                    arrayOf(alarm.medicineId, alarm.doseTime)
                ).use { schedCursor ->
                    if (!schedCursor.moveToFirst()) {
                        Log.w(TAG, "Schedule ${alarm.doseTime} for ${alarm.medicineId} not found in SQLite. Invalidating alarm ${alarm.id}.")
                        return null
                    }
                    val reminderEnabled = schedCursor.getInt(0) == 1
                    if (!reminderEnabled) {
                        Log.w(TAG, "Schedule ${alarm.doseTime} for ${alarm.medicineId} is disabled. Invalidating alarm ${alarm.id}.")
                        return null
                    }
                    if (!schedCursor.isNull(1)) {
                        updatedDays = schedCursor.getString(1)?.takeIf { it.isNotEmpty() } ?: updatedDays
                    }
                }
            }

            return alarm.copy(
                startDate = dbStartDate ?: alarm.startDate,
                endDate = dbEndDate,
                daysOfWeek = updatedDays
            )
        }
    }

    /**
     * Computes the next valid trigger timestamp strictly after [afterMillis], respecting
     * startDate, endDate, and daysOfWeek. Returns null if no future occurrence exists.
     */
    fun computeNextValidTriggerTimestamp(
        alarm: KeepRemindAlarmModel,
        afterMillis: Long
    ): Long? {
        if (alarm.isSnooze || alarm.isOneShot) return null

        val parts = alarm.doseTime.split(":")
        if (parts.size != 2) return null
        val hour = parts[0].toIntOrNull() ?: return null
        val minute = parts[1].toIntOrNull() ?: return null

        val allowedDays = parseAllowedDays(alarm.daysOfWeek)
        val dateFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)

        val cal = Calendar.getInstance().apply {
            timeInMillis = afterMillis
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (cal.timeInMillis <= afterMillis) {
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }

        for (i in 0 until 366) {
            val dateStr = dateFormat.format(Date(cal.timeInMillis))
            val endDate = alarm.endDate
            if (!endDate.isNullOrEmpty() && dateStr > endDate) {
                return null
            }

            val startDate = alarm.startDate
            val afterStart = startDate.isNullOrEmpty() || dateStr >= startDate
            val isoDay = calendarDayToIsoWeekday(cal.get(Calendar.DAY_OF_WEEK))
            if (afterStart && isoDay in allowedDays) {
                return cal.timeInMillis
            }
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }

        return null
    }

    private fun parseAllowedDays(daysCsv: String): Set<Int> {
        val parsed = daysCsv.split(",")
            .mapNotNull { it.trim().toIntOrNull() }
            .filter { it in 1..7 }
            .toSet()
        return if (parsed.isEmpty()) setOf(1, 2, 3, 4, 5, 6, 7) else parsed
    }

    private fun calendarDayToIsoWeekday(calendarDay: Int): Int {
        return if (calendarDay == Calendar.SUNDAY) 7 else calendarDay - 1
    }

    private fun findDatabaseFile(context: Context): File? {
        val candidates = listOf(
            File(context.applicationInfo.dataDir, "app_flutter/keepremind.sqlite"),
            File(context.filesDir.parentFile, "app_flutter/keepremind.sqlite"),
            context.getDatabasePath("keepremind.sqlite")
        )
        return candidates.firstOrNull { it.exists() && it.isFile }
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            return alarmManager?.canScheduleExactAlarms() ?: false
        }
        return true
    }

    fun canUseFullScreenIntent(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            return notificationManager?.canUseFullScreenIntent() ?: false
        }
        return true
    }
}
