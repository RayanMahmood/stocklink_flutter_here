package pk.stocklink

import android.content.*
import android.graphics.BitmapFactory
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import android.os.Bundle
import android.os.CancellationSignal
import android.os.ParcelFileDescriptor
import android.print.*
import java.io.FileOutputStream
import android.util.Base64
import androidx.activity.ComponentActivity
import androidx.activity.compose.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.Alignment
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.text.input.*
import androidx.compose.ui.unit.dp
import androidx.room.*
import kotlinx.coroutines.*
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

private val Navy = Color(0xFF102D46)
private val Teal = Color(0xFF006D69)
private val Mint = Color(0xFFE7F4F1)
private val StockColors = lightColorScheme(
    primary = Teal, onPrimary = Color.White, primaryContainer = Mint,
    secondary = Navy, secondaryContainer = Color(0xFFC9EFE7), onSecondaryContainer = Navy,
    background = Color(0xFFF2F7F7), onBackground = Navy, onSurface = Navy,
    surface = Color.White, surfaceContainer = Color.White, surfaceVariant = Mint,
    onSurfaceVariant = Color(0xFF486170), outline = Color(0xFF577679),
    outlineVariant = Color(0xFFCCDEDE)
)

class MainActivity : ComponentActivity() {
    private val store by lazy {
        Room.databaseBuilder(applicationContext, LocalStore::class.java, "stocklink").build()
    }

    private fun request(body: JSONObject): JSONObject {
        val sessions = store.sessions()
        val connection = URL("http://10.0.2.2:8787").openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 5000
            connection.readTimeout = 15000
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "application/json")
            connection.setRequestProperty("Authorization", sessions.current().orEmpty())
            connection.outputStream.use { it.write(body.toString().toByteArray()) }
            val result = JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
            if (result.has("error")) error(result.getString("error"))
            if (result.has("token") || result.getString("page") == "Login") {
                sessions.save(LocalStore.Session(result.optString("token")))
            }
            return result
        } finally {
            connection.disconnect()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(colorScheme = StockColors, shapes = Shapes(
                small = RoundedCornerShape(12.dp), medium = RoundedCornerShape(18.dp)
            )) {
                Marketplace()
            }
        }
    }

    @Composable
    private fun Marketplace() {
        val scope = rememberCoroutineScope()
        var page by remember { mutableStateOf("") }
        var target by remember { mutableStateOf("") }
        var rows by remember { mutableStateOf(emptyList<JSONObject>()) }
        var busy by remember { mutableStateOf(false) }
        var failure by remember { mutableStateOf("") }
        val form = remember { mutableStateMapOf<String, String>() }
        val history = remember { mutableStateListOf<Pair<String,String>>() }
        val scroll = rememberLazyGridState()
        fun load(next: String = page.ifEmpty { "Home" }, key: String = target, action: String = "", back: Boolean = false) {
            if (busy) return
            busy = true
            failure = ""
            val carry = next == page || next in listOf("Documents", "Business")
            val body = (if (carry) JSONObject(form.toMap()) else JSONObject())
                .put("page", next).put("target", key).put("action", action)
            scope.launch {
                try {
                    val result = withContext(Dispatchers.IO) { request(body) }
                    val destination = result.getString("page")
                    val newKey = result.optString("target")
                    if (destination in listOf("Login", "Home")) history.clear()
                    else if (back) history.removeAt(history.lastIndex)
                    else if (page != destination || key != target) history.add(page to target)
                    if (destination !in listOf("Documents","Business") &&
                        !(destination == page && page in listOf("Catalogue","Reset"))) form.clear()
                    page = destination
                    target = newKey
                    val data = result.getJSONArray("rows")
                    rows = List(data.length()) { data.getJSONObject(it) }
                    for (row in rows) {
                        if (row.has("key")) {
                            val name = row.getString("key")
                            if (name !in form) form[name] = row.optJSONArray("options")?.getString(0) ?: row.optString("value")
                        }
                    }
                    scroll.scrollToItem(0)
                } catch (e: Exception) {
                    failure = e.message ?: "Connection failed"
                } finally {
                    busy = false
                }
            }
        }
        LaunchedEffect(Unit) { load() }
        fun previous() {
            history.lastOrNull()?.let { load(it.first, it.second, back = true) }
        }
        BackHandler(history.isNotEmpty() || busy) { previous() }
        val pick = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri ->
            if (uri != null) scope.launch {
                runCatching {
                    withContext(Dispatchers.IO) {
                        val bytes = contentResolver.openInputStream(uri)!!.use { input ->
                            val buffer = ByteArray(2800001)
                            var total = 0
                            while (total < buffer.size) {
                                val n = input.read(buffer, total, buffer.size-total)
                                if (n < 0) break
                                total += n
                            }
                            require(total < buffer.size) { "Choose an image under 2.8 MB" }
                            buffer.copyOf(total)
                        }
                        Base64.encodeToString(bytes, Base64.NO_WRAP)
                    }
                }.onSuccess { form["document"] = it }.onFailure { failure = it.message.orEmpty() }
            }
        }
        var invoice by remember { mutableStateOf("") }
        val export = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/pdf")) { uri ->
            if (uri != null) runCatching {
                contentResolver.openOutputStream(uri)!!.use { writeInvoice(invoice, it) }
            }.onFailure { failure = "Could not export invoice" }
        }
        Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
            Column(Modifier.safeDrawingPadding().imePadding()) {
                val header = Brush.horizontalGradient(listOf(Navy, Teal))
                Column(Modifier.fillMaxWidth().background(header).padding(horizontal = 18.dp, vertical = 10.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        if (history.isNotEmpty()) TextButton({ previous() }) { Text("Back", color = Color.White) }
                        Text("StockLink", Modifier.weight(1f), color = Color.White,
                            fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleLarge)
                        TextButton({ load() }, enabled = !busy) { Text("Refresh", color = Color.White) }
                    }
                    if (page.isNotBlank()) Text(if (page == "Login") "Sign in" else page,
                        Modifier.padding(bottom = 6.dp), color = Mint, style = MaterialTheme.typography.titleMedium)
                }
                if (busy) LinearProgressIndicator(Modifier.fillMaxWidth())
                if (failure.isNotEmpty()) Text(failure, Modifier.fillMaxWidth().background(MaterialTheme.colorScheme.errorContainer)
                    .padding(16.dp), color = MaterialTheme.colorScheme.onErrorContainer)
                LazyVerticalGrid(GridCells.Fixed(2), state = scroll,
                    contentPadding = PaddingValues(horizontal = 18.dp, vertical = 20.dp),
                    verticalArrangement = Arrangement.spacedBy(14.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    items(rows.size, span = { index ->
                        GridItemSpan(if (form["view"] == "Grid" && rows[index].optString("page") == "Product") 1 else 2)
                    }) { index ->
                        val row = rows[index]
                        val name = row.optString("key")
                        Column {
                            when {
                                row.has("minimum") -> Button({
                                    load("Compare", row.getString("minimum"), "Add minimum")
                                }) { Text("Add minimum") }
                                row.has("title") -> Text(row.getString("title"), style = MaterialTheme.typography.titleLarge,
                                    fontWeight = FontWeight.SemiBold, color = Navy)
                                row.has("text") -> Text(row.getString("text"),
                                    Modifier.fillMaxWidth().background(Mint, RoundedCornerShape(12.dp)).padding(14.dp))
                                row.has("page") -> OutlinedCard(onClick = {
                                    load(row.getString("page"),row.optString("target"))
                                }, modifier = Modifier.fillMaxWidth()) {
                                    Row(Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
                                        Text(row.getString("label"), Modifier.weight(1f), fontWeight = FontWeight.SemiBold)
                                        Text("›", color = Teal, style = MaterialTheme.typography.titleLarge)
                                    }
                                }
                                row.has("options") -> Row(Modifier.horizontalScroll(rememberScrollState()),
                                    horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    val options = row.getJSONArray("options")
                                    repeat(options.length()) {
                                        val value = options.getString(it)
                                        FilterChip(form[name] == value, { form[name] = value }, { Text(value) })
                                    }
                                }
                                name == "quantity" -> Row(verticalAlignment = androidx.compose.ui.Alignment.CenterVertically) {
                                    val count = form[name]?.toIntOrNull() ?: 0
                                    TextButton({ form[name] = (count - 1).coerceAtLeast(1).toString() }) { Text("Less") }
                                    OutlinedTextField(form[name].orEmpty(), { form[name] = it },
                                        Modifier.weight(1f), label = { Text("Quantity") })
                                    TextButton({ form[name] = (count + 1).toString() }) { Text("More") }
                                }
                                row.has("key") -> OutlinedTextField(form[name].orEmpty(), { form[name] = it },
                                    Modifier.fillMaxWidth(), label = { Text(row.getString("label").replaceFirstChar { it.uppercase() }) },
                                    visualTransformation = if (name == "password") PasswordVisualTransformation() else VisualTransformation.None)
                                row.has("buttons") -> {
                                    val actions = row.getJSONArray("buttons")
                                    repeat(actions.length()) {
                                        val label = actions.getString(it)
                                        Button({ load(action = label) }, modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
                                            shape = RoundedCornerShape(14.dp), enabled = !busy) { Text(label) }
                                    }
                                }
                                row.has("upload") -> Button({ pick.launch("image/*") }) {
                                    Text(if ("document" in form) "Replace attachment" else row.getString("upload"))
                                }
                                row.has("image") -> {
                                    val bitmap = remember(row) {
                                        val bytes = Base64.decode(row.getString("image"), Base64.DEFAULT)
                                        BitmapFactory.decodeByteArray(bytes,0,bytes.size,BitmapFactory.Options().apply { inSampleSize = 2 })
                                    }
                                    bitmap?.let { Image(it.asImageBitmap(),"Verification document") }
                                }
                                row.has("route") -> Route(row)
                                else -> {
                                    val text = row.optString("invoice",row.optString("share"))
                                    Text(text)
                                    Row {
                                        TextButton({
                                            getSystemService(ClipboardManager::class.java).setPrimaryClip(ClipData.newPlainText("StockLink",text))
                                        }) { Text("Copy") }
                                        TextButton({
                                            startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).apply {
                                                type = "text/plain"
                                                putExtra(Intent.EXTRA_TEXT,text)
                                            },"Share"))
                                        }) { Text("Share") }
                                        if (row.has("invoice")) TextButton({
                                            getSystemService(PrintManager::class.java).print("INV-$target", InvoicePrinter(text), null)
                                        }) { Text("Print") }
                                        if (row.has("invoice")) TextButton({
                                            invoice = text
                                            export.launch("INV-$target.pdf")
                                        }) { Text("Save PDF") }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

private fun writeInvoice(invoice: String, output: java.io.OutputStream) {
    val pdf = PdfDocument()
    try {
        val paint = Paint().apply { textSize = 13f }
        val lines = invoice.lines().flatMap { it.chunked(40) }
        lines.chunked(40).forEachIndexed { index, block ->
            val sheet = pdf.startPage(PdfDocument.PageInfo.Builder(595,842,index+1).create())
            block.forEachIndexed { i, text -> sheet.canvas.drawText(text,32f,40f+i*19,paint) }
            pdf.finishPage(sheet)
        }
        pdf.writeTo(output)
    } finally {
        pdf.close()
    }
}

private class InvoicePrinter(private val invoice: String) : PrintDocumentAdapter() {
    override fun onLayout(old: PrintAttributes?, new: PrintAttributes, signal: CancellationSignal,
                          callback: LayoutResultCallback, extras: Bundle?) {
        if (signal.isCanceled) callback.onLayoutCancelled()
        else callback.onLayoutFinished(PrintDocumentInfo.Builder("invoice.pdf").build(), true)
    }

    override fun onWrite(pages: Array<out PageRange>, destination: ParcelFileDescriptor,
                         signal: CancellationSignal, callback: WriteResultCallback) {
        if (signal.isCanceled) return callback.onWriteCancelled()
        runCatching {
            FileOutputStream(destination.fileDescriptor).use { writeInvoice(invoice, it) }
        }.onSuccess { callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES)) }
            .onFailure { callback.onWriteFailed(it.message) }
    }
}

@Composable
fun Route(row: JSONObject) {
    val cities = mapOf("Lahore" to Offset(74.36f,31.52f),"Karachi" to Offset(67.01f,24.86f),
        "Islamabad" to Offset(73.04f,33.68f),"Multan" to Offset(71.52f,30.2f))
    Text("Simulated route · no GPS")
    Canvas(Modifier.fillMaxWidth().height(140.dp).background(Color(0xffdcefea))) {
        fun point(city: String, fallback: Offset): Offset {
            val c = cities[city] ?: return fallback
            return Offset((c.x-66)/10*size.width,(35-c.y)/12*size.height)
        }
        val start = point(row.getString("from"), Offset(20f,size.height/2))
        val end = point(row.getString("to"), Offset(size.width-20,size.height/2))
        drawLine(Color.Gray,start,end,6f)
        drawCircle(Navy,10f,start)
        drawCircle(Navy,10f,end)
        drawCircle(Teal,15f,start+(end-start)*(row.getInt("route")/100f))
    }
}