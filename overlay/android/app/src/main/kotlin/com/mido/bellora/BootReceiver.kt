package com.mido.bellora

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        BellScheduler.schedule(c, i.action ?: "system")
    }
}

class RenewReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        BellScheduler.schedule(c, "daily-renew")
    }
}
