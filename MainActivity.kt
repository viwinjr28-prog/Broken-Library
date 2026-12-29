package com.applock.pro

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            AppLockTheme {
                var pin by remember { mutableStateOf("") }
                var selectedPalette by remember { mutableStateOf(Prefs.getPalette(this)) }
                var amoled by remember { mutableStateOf(Prefs.isAmoled(this)) }
                var lockAll by remember { mutableStateOf(Prefs.isLockAll(this)) }

                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .verticalScroll(rememberScrollState())
                        .padding(20.dp)
                ) {
                    Text("AppLock Pro", fontSize = 28.sp, fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(16.dp))

                    // PIN Section
                    OutlinedTextField(
                        value = pin,
                        onValueChange = { if (it.length <= 4 && it.all { c -> c.isDigit() }) pin = it },
                        label = { Text("Set 4-digit PIN") },
                        modifier = Modifier.fillMaxWidth()
                    )
                    Spacer(Modifier.height(8.dp))
                    Button(onClick = {
                        if (pin.length == 4) {
                            Prefs.setPin(this@MainActivity, pin)
                            Toast.makeText(this@MainActivity, "PIN saved", Toast.LENGTH_SHORT).show()
                        } else {
                            Toast.makeText(this@MainActivity, "Enter 4 digits", Toast.LENGTH_SHORT).show()
                        }
                    }, modifier = Modifier.fillMaxWidth()) {
                        Text("Save PIN")
                    }

                    Spacer(Modifier.height(20.dp))

                    // Permissions
                    Text("Permissions", fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(8.dp))
                    Button(onClick = {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    }, modifier = Modifier.fillMaxWidth()) {
                        Text("Enable Accessibility Service")
                    }
                    Spacer(Modifier.height(8.dp))
                    Button(onClick = {
                        startActivity(Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        ))
                    }, modifier = Modifier.fillMaxWidth()) {
                        Text("Allow Display Over Other Apps")
                    }
                    Spacer(Modifier.height(8.dp))
                    Button(onClick = {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName")))
                    }, modifier = Modifier.fillMaxWidth()) {
                        Text("Battery / App Info (Set Unrestricted)")
                    }

                    Spacer(Modifier.height(20.dp))

                    // Lock behavior
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text("Lock All Apps", modifier = Modifier.weight(1f))
                        Switch(checked = lockAll, onCheckedChange = {
                            lockAll = it
                            Prefs.setLockAll(this@MainActivity, it)
                        })
                    }
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text("Pure Black (AMOLED)", modifier = Modifier.weight(1f))
                        Switch(checked = amoled, onCheckedChange = {
                            amoled = it
                            Prefs.setAmoled(this@MainActivity, it)
                        })
                    }

                    Spacer(Modifier.height(20.dp))

                    // mpvRx-inspired Theme Picker
                    Text("mpvRx Theme Palettes", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                    Spacer(Modifier.height(8.dp))

                    palettes.chunked(2).forEach { row ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            row.forEach { p ->
                                val selected = selectedPalette == p.id
                                Card(
                                    modifier = Modifier
                                        .weight(1f)
                                        .border(
                                            width = if (selected) 2.dp else 1.dp,
                                            color = if (selected) MaterialTheme.colorScheme.primary else Color.Gray,
                                            shape = RoundedCornerShape(12.dp)
                                        )
                                        .clickable {
                                            selectedPalette = p.id
                                            Prefs.setPalette(this@MainActivity, p.id)
                                        },
                                    shape = RoundedCornerShape(12.dp)
                                ) {
                                    Column(
                                        modifier = Modifier
                                            .background(Color(p.background))
                                            .padding(12.dp)
                                    ) {
                                        Box(
                                            modifier = Modifier
                                                .size(24.dp)
                                                .background(Color(p.primary), RoundedCornerShape(6.dp))
                                        )
                                        Spacer(Modifier.height(8.dp))
                                        Text(
                                            p.name,
                                            color = Color.White,
                                            fontWeight = FontWeight.Medium,
                                            fontSize = 13.sp
                                        )
                                    }
                                }
                            }
                        }
                        Spacer(Modifier.height(10.dp))
                    }
                }
            }
        }
    }
}
