package com.qasim.masehq

import android.app.AlertDialog
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.Gravity
import android.view.View
import android.widget.*
import androidx.activity.ComponentActivity
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.FileProvider
import com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions
import com.google.mlkit.vision.documentscanner.GmsDocumentScanning
import com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class MainActivity : ComponentActivity() {

    private val docsDir by lazy { File(filesDir, "docs").apply { mkdirs() } }
    private lateinit var listView: ListView
    private lateinit var search: EditText
    private var docs = listOf<File>()

    private val scanResult =
        registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { result ->
            if (result.resultCode != RESULT_OK) return@registerForActivityResult
            val pdf = GmsDocumentScanningResult.fromActivityResultIntent(result.data)?.pdf
                ?: return@registerForActivityResult
            val stamp = SimpleDateFormat("yyyy-MM-dd HH-mm-ss", Locale.US).format(Date())
            val target = File(docsDir, "مستند $stamp.pdf")
            try {
                contentResolver.openInputStream(pdf.uri)!!.use { input ->
                    target.outputStream().use { input.copyTo(it) }
                }
                refresh()
                rename(target)
            } catch (e: Exception) {
                target.delete()
                toast("تعذر حفظ المستند")
            }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val green = Color.parseColor("#0B6E4F")
        val pad = (16 * resources.displayMetrics.density).toInt()

        val title = TextView(this).apply {
            text = "ماسح Q"
            textSize = 24f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            setBackgroundColor(green)
            setPadding(pad, pad, pad, pad)
        }
        search = EditText(this).apply {
            hint = "ابحث عن مستند"
            setSingleLine()
            addTextChangedListener(object : TextWatcher {
                override fun afterTextChanged(s: Editable?) = refresh()
                override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            })
        }
        val empty = TextView(this).apply {
            text = "لا توجد مستندات"
            gravity = Gravity.CENTER
        }
        listView = ListView(this).apply {
            setOnItemClickListener { _, _, i, _ -> menu(docs[i]) }
        }
        val scan = Button(this).apply {
            text = "مسح مستند"
            textSize = 20f
            setTextColor(Color.WHITE)
            setBackgroundColor(green)
            setOnClickListener { startScan() }
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            fitsSystemWindows = true
            addView(title)
            addView(search)
            val fill = LinearLayout.LayoutParams(-1, 0, 1f)
            val frame = FrameLayout(this@MainActivity)
            frame.addView(listView)
            frame.addView(empty)
            addView(frame, fill)
            addView(scan, LinearLayout.LayoutParams(-1, -2).apply { setMargins(pad, pad, pad, pad) })
        }
        listView.emptyView = empty
        setContentView(root)
        refresh()
    }

    private fun startScan() {
        val options = GmsDocumentScannerOptions.Builder()
            .setGalleryImportAllowed(true)
            .setResultFormats(GmsDocumentScannerOptions.RESULT_FORMAT_PDF)
            .setScannerMode(GmsDocumentScannerOptions.SCANNER_MODE_FULL)
            .build()
        GmsDocumentScanning.getClient(options).getStartScanIntent(this)
            .addOnSuccessListener { scanResult.launch(IntentSenderRequest.Builder(it).build()) }
            .addOnFailureListener { toast("تعذر فتح الماسح: ${it.localizedMessage}") }
    }

    private fun refresh() {
        val q = search.text.toString().trim()
        docs = docsDir.listFiles().orEmpty()
            .filter { it.name.contains(q, ignoreCase = true) }
            .sortedByDescending { it.lastModified() }
        listView.adapter = ArrayAdapter(
            this, android.R.layout.simple_list_item_1, docs.map { it.nameWithoutExtension }
        )
    }

    private fun menu(file: File) {
        val items = arrayOf("فتح", "مشاركة", "إعادة تسمية", "حذف")
        AlertDialog.Builder(this)
            .setTitle(file.nameWithoutExtension)
            .setItems(items) { _, i ->
                when (i) {
                    0 -> send(file, Intent.ACTION_VIEW)
                    1 -> send(file, Intent.ACTION_SEND)
                    2 -> rename(file)
                    3 -> confirmDelete(file)
                }
            }
            .show()
    }

    private fun send(file: File, action: String) {
        val uri = FileProvider.getUriForFile(this, "$packageName.files", file)
        val intent = Intent(action).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        if (action == Intent.ACTION_VIEW) {
            intent.setDataAndType(uri, "application/pdf")
        } else {
            intent.type = "application/pdf"
            intent.putExtra(Intent.EXTRA_STREAM, uri)
        }
        try {
            startActivity(Intent.createChooser(intent, file.nameWithoutExtension))
        } catch (e: Exception) {
            toast("لا يوجد تطبيق مناسب")
        }
    }

    private fun rename(file: File) {
        val input = EditText(this).apply {
            setText(file.nameWithoutExtension)
            setSingleLine()
            selectAll()
        }
        AlertDialog.Builder(this)
            .setTitle("اسم المستند")
            .setView(input)
            .setPositiveButton("حفظ") { _, _ ->
                val name = input.text.toString().replace(Regex("[/\\\\:*?\"<>|]"), " ").trim()
                val target = File(docsDir, "$name.pdf")
                when {
                    name.isEmpty() || target == file -> {}
                    target.exists() -> toast("يوجد مستند بهذا الاسم")
                    !file.renameTo(target) -> toast("تعذر تغيير الاسم")
                }
                refresh()
            }
            .setNegativeButton("إلغاء", null)
            .show()
    }

    private fun confirmDelete(file: File) {
        AlertDialog.Builder(this)
            .setTitle("حذف المستند؟")
            .setMessage(file.nameWithoutExtension)
            .setPositiveButton("حذف") { _, _ -> file.delete(); refresh() }
            .setNegativeButton("إلغاء", null)
            .show()
    }

    private fun toast(message: String) = Toast.makeText(this, message, Toast.LENGTH_LONG).show()
}
