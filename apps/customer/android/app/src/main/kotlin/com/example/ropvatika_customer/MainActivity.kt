package com.example.ropvatika_customer

import android.accounts.AccountManager
import android.content.ContentProviderOperation
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.ContactsContract
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "com.ropvatika.customer/contacts"
    private val PERMISSIONS_CHANNEL = "com.ropvatika.customer/permissions"
    private val SECURITY_CHANNEL = "com.ropvatika.customer/security"
    private val PERMISSION_REQUEST_CODE = 2001
    private val CONTACT_PERMISSION_REQUEST_CODE = 2002
    private var permissionCallback: MethodChannel.Result? = null
    private var contactPermissionCallback: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setSecureScreen" -> {
                    val secure = call.argument<Boolean>("secure") ?: false
                    runOnUiThread {
                        if (secure) {
                            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasContactPermission" -> {
                    val granted = ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED
                    result.success(granted)
                }
                "requestContactPermission" -> {
                    if (ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else {
                        contactPermissionCallback = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(android.Manifest.permission.READ_CONTACTS, android.Manifest.permission.WRITE_CONTACTS),
                            CONTACT_PERMISSION_REQUEST_CODE
                        )
                    }
                }
                "getPhoneContacts" -> {
                    if (ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_CONTACTS) 
                        != PackageManager.PERMISSION_GRANTED) {
                        result.success(emptyList<Map<String, String>>())
                        return@setMethodCallHandler
                    }

                    Thread {
                        val contactsList = ArrayList<Map<String, String>>()
                        val seenNumbers = HashSet<String>()
                        try {
                            val cursor = contentResolver.query(
                                ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                                arrayOf(
                                    ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                                    ContactsContract.CommonDataKinds.Phone.NUMBER,
                                    ContactsContract.CommonDataKinds.Phone.PHOTO_URI
                                ),
                                null,
                                null,
                                "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} ASC"
                            )

                            cursor?.use { c ->
                                val nameIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME)
                                val numIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.NUMBER)
                                val photoIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.PHOTO_URI)

                                while (c.moveToNext()) {
                                    val rawName = if (nameIdx >= 0) c.getString(nameIdx) ?: "" else ""
                                    val rawNumber = if (numIdx >= 0) c.getString(numIdx) ?: "" else ""
                                    val photoUri = if (photoIdx >= 0) c.getString(photoIdx) ?: "" else ""

                                    val digitsOnly = rawNumber.replace("[^0-9+]".toRegex(), "")
                                    if (digitsOnly.isNotEmpty() && !seenNumbers.contains(digitsOnly)) {
                                        seenNumbers.add(digitsOnly)
                                        contactsList.add(mapOf(
                                            "name" to rawName,
                                            "phone" to rawNumber,
                                            "photoUri" to photoUri
                                        ))
                                    }
                                }
                            }
                            runOnUiThread {
                                result.success(contactsList)
                            }
                        } catch (e: Exception) {
                            runOnUiThread {
                                result.error("READ_CONTACTS_ERROR", e.localizedMessage, null)
                            }
                        }
                    }.start()
                }
                "openContactEditor" -> {
                    val name = call.argument<String>("name") ?: ""
                    val phone = call.argument<String>("phone") ?: ""
                    val company = call.argument<String>("company") ?: ""
                    val email = call.argument<String>("email") ?: ""
                    val note = call.argument<String>("note") ?: ""

                    try {
                        val intent = Intent(Intent.ACTION_INSERT, ContactsContract.Contacts.CONTENT_URI).apply {
                            putExtra(ContactsContract.Intents.Insert.NAME, name)
                            putExtra(ContactsContract.Intents.Insert.PHONE, phone)
                            if (company.isNotEmpty()) {
                                putExtra(ContactsContract.Intents.Insert.COMPANY, company)
                            }
                            if (email.isNotEmpty()) {
                                putExtra(ContactsContract.Intents.Insert.EMAIL, email)
                            }
                            if (note.isNotEmpty()) {
                                putExtra(ContactsContract.Intents.Insert.NOTES, note)
                            }
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("INTENT_ERROR", e.localizedMessage, null)
                    }
                }
                "openNewContact" -> {
                    try {
                        val intent = Intent(Intent.ACTION_INSERT, ContactsContract.Contacts.CONTENT_URI).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("INTENT_ERROR", e.localizedMessage, null)
                    }
                }
                "openContactsApp" -> {
                    try {
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            data = ContactsContract.Contacts.CONTENT_URI
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        try {
                            val intent = Intent(Intent.ACTION_MAIN).apply {
                                addCategory(Intent.CATEGORY_APP_CONTACTS)
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (ex: Exception) {
                            result.error("OPEN_CONTACTS_ERROR", ex.localizedMessage, null)
                        }
                    }
                }
                "saveContactDirect" -> {
                    val name = call.argument<String>("name") ?: ""
                    val phone = call.argument<String>("phone") ?: ""
                    val company = call.argument<String>("company") ?: ""

                    // Check if WRITE_CONTACTS permission is granted
                    if (ContextCompat.checkSelfPermission(this, android.Manifest.permission.WRITE_CONTACTS) 
                        != PackageManager.PERMISSION_GRANTED) {
                        // Fallback to opening system contact editor immediately
                        try {
                            val intent = Intent(Intent.ACTION_INSERT, ContactsContract.Contacts.CONTENT_URI).apply {
                                putExtra(ContactsContract.Intents.Insert.NAME, name)
                                putExtra(ContactsContract.Intents.Insert.PHONE, phone)
                                if (company.isNotEmpty()) {
                                    putExtra(ContactsContract.Intents.Insert.COMPANY, company)
                                }
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("PERMISSION_AND_INTENT_ERROR", e.localizedMessage, null)
                        }
                        return@setMethodCallHandler
                    }

                    try {
                        // Detect active Google/Device account if available for proper aggregation
                        var accountName: String? = null
                        var accountType: String? = null
                        try {
                            if (ContextCompat.checkSelfPermission(this, "android.permission.GET_ACCOUNTS") == PackageManager.PERMISSION_GRANTED) {
                                val accounts = AccountManager.get(this).accounts
                                val googleAcc = accounts.firstOrNull { it.type.equals("com.google", ignoreCase = true) }
                                    ?: accounts.firstOrNull()
                                if (googleAcc != null) {
                                    accountName = googleAcc.name
                                    accountType = googleAcc.type
                                }
                            }
                        } catch (_: Exception) {}

                        val ops = ArrayList<ContentProviderOperation>()
                        val rawContactInsertIndex = ops.size
                        val rawContactBuilder = ContentProviderOperation.newInsert(ContactsContract.RawContacts.CONTENT_URI)
                        if (accountName != null && accountType != null) {
                            rawContactBuilder.withValue(ContactsContract.RawContacts.ACCOUNT_TYPE, accountType)
                            rawContactBuilder.withValue(ContactsContract.RawContacts.ACCOUNT_NAME, accountName)
                        } else {
                            rawContactBuilder.withValue(ContactsContract.RawContacts.ACCOUNT_TYPE, null)
                            rawContactBuilder.withValue(ContactsContract.RawContacts.ACCOUNT_NAME, null)
                        }
                        ops.add(rawContactBuilder.build())

                        ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
                            .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, rawContactInsertIndex)
                            .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.StructuredName.CONTENT_ITEM_TYPE)
                            .withValue(ContactsContract.CommonDataKinds.StructuredName.DISPLAY_NAME, name)
                            .build())

                        ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
                            .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, rawContactInsertIndex)
                            .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE)
                            .withValue(ContactsContract.CommonDataKinds.Phone.NUMBER, phone)
                            .withValue(ContactsContract.CommonDataKinds.Phone.TYPE, ContactsContract.CommonDataKinds.Phone.TYPE_MOBILE)
                            .build())

                        if (company.isNotEmpty()) {
                            ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
                                .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, rawContactInsertIndex)
                                .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.Organization.CONTENT_ITEM_TYPE)
                                .withValue(ContactsContract.CommonDataKinds.Organization.COMPANY, company)
                                .build())
                        }

                        contentResolver.applyBatch(ContactsContract.AUTHORITY, ops)
                        result.success(true)
                    } catch (e: Exception) {
                        // Robust fallback to universal contact insertion intent if batch fails
                        try {
                            val intent = Intent(Intent.ACTION_INSERT, ContactsContract.Contacts.CONTENT_URI).apply {
                                putExtra(ContactsContract.Intents.Insert.NAME, name)
                                putExtra(ContactsContract.Intents.Insert.PHONE, phone)
                                if (company.isNotEmpty()) {
                                    putExtra(ContactsContract.Intents.Insert.COMPANY, company)
                                }
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (ex: Exception) {
                            result.error("INSERT_FAILED", e.localizedMessage, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSIONS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestAppPermissions" -> {
                    val permissions = mutableListOf(
                        android.Manifest.permission.READ_CONTACTS,
                        android.Manifest.permission.WRITE_CONTACTS,
                        android.Manifest.permission.RECORD_AUDIO,
                        android.Manifest.permission.CAMERA,
                        android.Manifest.permission.ACCESS_FINE_LOCATION,
                        android.Manifest.permission.ACCESS_COARSE_LOCATION
                    )
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        permissions.add(android.Manifest.permission.POST_NOTIFICATIONS)
                        permissions.add(android.Manifest.permission.READ_MEDIA_IMAGES)
                        permissions.add(android.Manifest.permission.READ_MEDIA_VIDEO)
                    } else {
                        permissions.add(android.Manifest.permission.READ_EXTERNAL_STORAGE)
                        permissions.add(android.Manifest.permission.WRITE_EXTERNAL_STORAGE)
                    }

                    val ungranted = permissions.filter {
                        ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED
                    }

                    if (ungranted.isEmpty()) {
                        result.success(getPermissionStatusMap())
                    } else {
                        permissionCallback = result
                        ActivityCompat.requestPermissions(this, ungranted.toTypedArray(), PERMISSION_REQUEST_CODE)
                    }
                }
                "checkPermissionStatus" -> {
                    result.success(getPermissionStatusMap())
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getPermissionStatusMap(): Map<String, Boolean> {
        val hasContacts = ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED
        val hasMic = ContextCompat.checkSelfPermission(this, android.Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
        val hasCamera = ContextCompat.checkSelfPermission(this, android.Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
        val hasLoc = ContextCompat.checkSelfPermission(this, android.Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val hasPhotosVideos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_MEDIA_VIDEO) == PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }
        val hasNotif = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(this, android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        return mapOf(
            "contacts" to hasContacts,
            "microphone" to hasMic,
            "notifications" to hasNotif,
            "camera" to hasCamera,
            "location" to hasLoc,
            "photos_videos" to hasPhotosVideos
        )
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST_CODE) {
            permissionCallback?.success(getPermissionStatusMap())
            permissionCallback = null
        } else if (requestCode == CONTACT_PERMISSION_REQUEST_CODE) {
            val hasContacts = ContextCompat.checkSelfPermission(this, android.Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED
            contactPermissionCallback?.success(hasContacts)
            contactPermissionCallback = null
        }
    }
}
