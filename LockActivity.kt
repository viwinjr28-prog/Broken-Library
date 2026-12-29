package com.applock.pro

import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class LockActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val targetPkg = intent.getStringExtra("pkg") ?: ""

        setContent {
            AppLockTheme {
                var pin by remember { mutableStateOf("") }
                var error by remember { mutableStateOf(false) }

                Column(
                    modifier = Modifier.fillMaxSize().padding(24.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center
                ) {
                    Text("App Locked", fontSize = 24.sp, fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(8.dp))
                    Text(targetPkg, fontSize = 12.sp, color = MaterialTheme.colorScheme.secondary)
                    Spacer(Modifier.height(32.dp))

                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        repeat(4) { i ->
                            Box(
                                modifier = Modifier.size(16.dp),
                                contentAlignment = Alignment.Center
                            ) {
                                Surface(
                                    shape = CircleShape,
                                    color = if (pin.length > i)
                                        MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surface,
                                    modifier = Modifier.size(if (pin.length > i) 14.dp else 10.dp)
                                ) {}
                            }
                        }
                    }

                    if (error) {
                        Spacer(Modifier.height(12.dp))
                        Text("Wrong PIN", color = MaterialTheme.colorScheme.error)
                    }

                    Spacer(Modifier.height(32.dp))

                    val keys = listOf("1","2","3","4","5","6","7","8","9","⌫","0","OK")
                    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        keys.chunked(3).forEach { row ->
                            Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                                row.forEach { key ->
                                    Button(
                                        onClick = {
                                            error = false
                                            when (key) {
                                                "⌫" -> if (pin.isNotEmpty()) pin = pin.dropLast(1)
                                                "OK" -> {
                                                    if (Prefs.checkPin(this@LockActivity, pin)) {
                                                        Session.unlock(targetPkg)
                                                        finish()
                                                    } else {
                                                        error = true
                                                        pin = ""
                                                    }
                                                }
                                                else -> if (pin.length < 4) pin += key
                                            }
                                        },
                                        modifier = Modifier.size(72.dp),
                                        shape = CircleShape
                                    ) {
                                        Text(key, fontSize = 20.sp)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    override fun onBackPressed() {
        moveTaskToBack(true)
    }
}
