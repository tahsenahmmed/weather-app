package com.atmos.weather.ui

import android.annotation.SuppressLint
import android.webkit.WebChromeClient
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceError
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.horizontalScroll
import androidx.compose.material3.AssistChip
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.atmos.weather.data.CityResult
import org.json.JSONObject

@SuppressLint("SetJavaScriptEnabled")
@Composable
fun RadarScreen(location: CityResult, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val html = remember(location.latitude, location.longitude, location.name) {
        radarDocument(location)
    }
    var selectedLayer by remember { mutableStateOf("Rain") }
    var mapLoading by remember { mutableStateOf(true) }
    var mapLoadFailed by remember { mutableStateOf(false) }
    val webView = remember {
        WebView(context).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.cacheMode = WebSettings.LOAD_DEFAULT
            settings.loadsImagesAutomatically = true
            settings.mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
            webChromeClient = WebChromeClient()
            webViewClient = object : WebViewClient() {
                override fun onPageStarted(view: WebView?, url: String?, favicon: android.graphics.Bitmap?) {
                    mapLoading = true
                    mapLoadFailed = false
                }

                override fun onPageFinished(view: WebView?, url: String?) {
                    mapLoading = false
                }

                override fun onReceivedError(
                    view: WebView?,
                    request: WebResourceRequest?,
                    error: WebResourceError?
                ) {
                    if (request?.isForMainFrame == true) {
                        mapLoading = false
                        mapLoadFailed = true
                    }
                }
            }
            setBackgroundColor(android.graphics.Color.rgb(18, 27, 34))
        }
    }

    DisposableEffect(webView) {
        onDispose {
            webView.stopLoading()
            webView.loadUrl("about:blank")
            webView.removeAllViews()
            webView.destroy()
        }
    }

    Scaffold(modifier = modifier, containerColor = MaterialTheme.colorScheme.background) { padding ->
        Column(
            Modifier.fillMaxSize().padding(padding).padding(horizontal = 16.dp, vertical = 12.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text("Weather radar", style = MaterialTheme.typography.headlineSmall)
                Text(
                    "Rain observations + short-range nowcast around ${location.name}",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            Box(Modifier.fillMaxWidth().height(440.dp)) {
                AndroidView(
                    factory = { webView },
                    update = { view ->
                        if (view.tag != html.hashCode()) {
                            view.tag = html.hashCode()
                            mapLoading = true
                            mapLoadFailed = false
                            view.loadDataWithBaseURL(
                                "https://www.openstreetmap.org/",
                                html,
                                "text/html",
                                "UTF-8",
                                null
                            )
                        }
                    },
                    modifier = Modifier.fillMaxSize()
                )
                if (mapLoading) {
                    Card(
                        modifier = Modifier.align(Alignment.Center),
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.surfaceContainerHigh
                        )
                    ) {
                        Row(
                            Modifier.padding(horizontal = 16.dp, vertical = 12.dp),
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            CircularProgressIndicator()
                            Text("Loading weather map…")
                        }
                    }
                }
                if (mapLoadFailed) {
                    Card(
                        modifier = Modifier.align(Alignment.Center),
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.surfaceContainerHigh
                        )
                    ) {
                        Column(
                            Modifier.padding(16.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Text("Map couldn't load", style = MaterialTheme.typography.titleMedium)
                            Text(
                                "Check your connection and try again.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                            Button(onClick = {
                                mapLoading = true
                                mapLoadFailed = false
                                webView.reload()
                            }) { Text("Retry map") }
                        }
                    }
                }
            }
            Card(colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerHigh)) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("Map layers", style = MaterialTheme.typography.titleMedium)
                    Text(
                        "Rain is observed radar imagery. Other layers are Open-Meteo model estimates, not radar observations.",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Row(
                        modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        listOf("Rain", "Clouds", "Temperature", "Wind", "Humidity", "UV", "Pressure").forEach { label ->
                            FilterChip(
                                selected = selectedLayer == label,
                                onClick = {
                                    selectedLayer = label
                                    val key = when (label) {
                                        "Clouds" -> "clouds"
                                        "Temperature" -> "temperature"
                                        "Wind" -> "wind"
                                        "Humidity" -> "humidity"
                                        "UV" -> "uv"
                                        "Pressure" -> "pressure"
                                        else -> "rain"
                                    }
                                    webView.evaluateJavascript("window.atmosSetLayer && window.atmosSetLayer('$key')", null)
                                },
                                label = { Text(label) }
                            )
                        }
                    }
                    Button(onClick = { webView.evaluateJavascript("window.atmosRefreshRadar && window.atmosRefreshRadar()", null) }) {
                        Text("Refresh radar")
                    }
                    Text(
                        "Use the timeline controls on the map to move through observed frames and the available short-range nowcast.",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
            Text(
                "Sources: LibreWXR (primary radar/nowcast), RainViewer (fallback), OpenStreetMap and Open-Meteo. Point readouts are model estimates, not station observations.",
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
    }
}

private fun radarDocument(location: CityResult): String {
    val latitude = location.latitude
    val longitude = location.longitude
    val place = JSONObject.quote(location.name)
    return """
<!doctype html>
<html><head><meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
<style>
html,body,#map{height:100%;width:100%;margin:0;background:#18232b;font-family:system-ui,sans-serif}
#map{position:absolute;inset:0}
.panel{position:absolute;z-index:1000;left:12px;right:12px;bottom:12px;padding:12px 14px;border-radius:20px;background:rgba(25,36,44,.92);color:#f3f6f8;box-shadow:0 5px 24px #0005}
.top{position:absolute;z-index:1000;top:12px;left:12px;padding:8px 12px;border-radius:14px;background:rgba(25,36,44,.92);color:#f3f6f8;font-size:12px}
.controls{display:flex;align-items:center;gap:9px}.controls button{border:0;border-radius:14px;background:#344b59;color:white;padding:9px 13px;font-size:14px}
input[type=range]{width:100%;accent-color:#a7d8e7}.meta{font-size:11px;color:#c1cdd3;margin-top:5px}
.leaflet-control-attribution{font-size:9px!important}
button:focus-visible,input:focus-visible{outline:3px solid #a7d8e7;outline-offset:3px}
button:disabled{opacity:.55;cursor:not-allowed}
.legend{position:absolute;z-index:1000;left:12px;bottom:118px;max-width:calc(100% - 24px);padding:9px 12px;border-radius:14px;background:rgba(25,36,44,.92);color:#f3f6f8;font-size:11px;box-shadow:0 3px 16px #0004}
.readout{position:absolute;z-index:1000;top:52px;left:12px;right:52px;padding:9px 12px;border-radius:14px;background:rgba(25,36,44,.92);color:#f3f6f8;font-size:11px;line-height:1.45;pointer-events:none;box-shadow:0 3px 16px #0004}.readout[hidden]{display:none}.legend{pointer-events:none}
</style></head>
<body><div id="map" role="application" aria-label="Interactive weather map"></div><div class="top" id="place"></div><div class="readout" id="readout" aria-live="polite" hidden>Tap the map to inspect local model conditions.</div><div class="legend" id="legend" aria-live="polite">Rain · observed precipitation</div>
<div class="panel"><div class="controls"><button id="prev" type="button" aria-label="Previous radar frame" title="Previous frame">‹</button><button id="play" type="button" aria-label="Play radar animation">Play</button><button id="next" type="button" aria-label="Next radar frame" title="Next frame">›</button><span id="time" role="status" aria-live="polite">Loading radar…</span></div>
<input id="frame" type="range" min="0" max="0" value="0" aria-label="Radar timeline"><div class="meta" id="source" role="status" aria-live="polite">LibreWXR observed radar + short-range nowcast · RainViewer fallback</div></div>
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
<script>
(function(){
var lat=$latitude,lon=$longitude,frames=[],index=0,playing=false,timer=null,radar=null,gridLayer=null,layer='rain',radarMaxZoom=7,readoutRequest=0,gridRequest=0,gridTimer=null,gridAbort=null,radarRequest=0,radarAbort=null;
document.getElementById('place').textContent=$place;
var map=L.map('map',{zoomControl:false,preferCanvas:true}).setView([lat,lon],5);
L.control.zoom({position:'topright'}).addTo(map);
L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png',{maxZoom:7,attribution:'© OpenStreetMap'}).addTo(map);
L.circleMarker([lat,lon],{radius:8,color:'#ffffff',weight:3,fillColor:'#477f9a',fillOpacity:1}).addTo(map);
function setTime(){var f=frames[index];if(!f)return;document.getElementById('time').textContent=new Date(f.time*1000).toLocaleTimeString([], {hour:'numeric',minute:'2-digit'})+(f.forecast?' · nowcast':'');document.getElementById('frame').value=index;if(radar)map.removeLayer(radar);radar=L.tileLayer(f.host+f.path+'/256/{z}/{x}/{y}/2/1_1.png',{opacity:.78,maxNativeZoom:radarMaxZoom,maxZoom:radarMaxZoom});if(layer==='rain')radar.addTo(map);}
function stop(){playing=false;if(timer)clearInterval(timer);timer=null;document.getElementById('play').textContent='Play';}
function step(delta){if(!frames.length)return;index=(index+delta+frames.length)%frames.length;setTime();}
document.getElementById('prev').onclick=function(){stop();step(-1)};
document.getElementById('next').onclick=function(){stop();step(1)};
document.getElementById('play').onclick=function(){if(playing){stop();return;}if(frames.length<2)return;playing=true;this.textContent='Pause';timer=setInterval(function(){step(1)},700);};
document.getElementById('frame').oninput=function(){stop();index=Number(this.value);setTime();};
function updateLegend(){var labels={rain:'Rain · observed precipitation',clouds:'Cloud cover · %',temperature:'Temperature · °C',wind:'Wind speed · km/h',humidity:'Relative humidity · %',uv:'UV index',pressure:'Sea-level pressure · hPa'};document.getElementById('legend').textContent=labels[layer]||'Weather layer';}
map.on('click',function(e){var request=++readoutRequest,el=document.getElementById('readout');el.hidden=false;el.textContent='Loading local conditions…';var url='https://api.open-meteo.com/v1/forecast?latitude='+e.latlng.lat.toFixed(3)+'&longitude='+e.latlng.lng.toFixed(3)+'&current=temperature_2m,cloud_cover,wind_speed_10m,relative_humidity_2m,uv_index,pressure_msl&timezone=auto';fetch(url).then(function(r){if(!r.ok)throw Error('weather');return r.json();}).then(function(data){if(request!==readoutRequest)return;var v=data.current||{},fmt=function(n,suffix){return typeof n==='number'?n+suffix:'—'};el.textContent='Selected point · '+e.latlng.lat.toFixed(2)+'°, '+e.latlng.lng.toFixed(2)+'°  |  '+fmt(v.temperature_2m,'°C')+' · wind '+fmt(v.wind_speed_10m,' km/h')+' · humidity '+fmt(v.relative_humidity_2m,'%')+' · clouds '+fmt(v.cloud_cover,'%')+' · UV '+fmt(v.uv_index,'')+' · pressure '+fmt(v.pressure_msl,' hPa');}).catch(function(){if(request===readoutRequest)el.textContent='Local conditions unavailable for this point';});});
function color(v){if(layer==='clouds')return v<20?'#8bc9f5':v<50?'#56b4a8':v<80?'#8b9bb2':'#596579';
if(layer==='temperature')return v<10?'#438ce0':v<20?'#42b9b0':v<30?'#ffb547':'#e85d52';
if(layer==='wind')return v<10?'#55b98a':v<20?'#b6c94c':v<35?'#ffa34a':'#e65b58';
if(layer==='humidity')return v<35?'#e5a34b':v<60?'#64b9a8':v<80?'#559fe0':'#7776c8';
if(layer==='uv')return v<3?'#55b98a':v<6?'#e3c34d':v<8?'#f39a42':'#e65b58';
return v<1000?'#e68b55':v<1015?'#58b7a8':'#578fce';}
function loadGrid(){var request=++gridRequest;if(gridAbort)gridAbort.abort();gridAbort=new AbortController();var bounds=map.getBounds(),north=bounds.getNorth(),south=bounds.getSouth(),west=bounds.getWest(),east=bounds.getEast(),stepLat=Math.max(.035,(north-south)/8),stepLon=Math.max(.035,(east-west)/8),lats=[],lons=[];for(var y=0;y<9;y++)for(var x=0;x<9;x++){lats.push(Math.max(-85,Math.min(85,south+y*(north-south)/8)));lons.push(Math.max(-180,Math.min(180,west+x*(east-west)/8)));}
var vars='temperature_2m,cloud_cover,wind_speed_10m,relative_humidity_2m,uv_index,pressure_msl',key={clouds:'cloud_cover',temperature:'temperature_2m',wind:'wind_speed_10m',humidity:'relative_humidity_2m',uv:'uv_index',pressure:'pressure_msl'}[layer];if(!key)return;
fetch('https://api.open-meteo.com/v1/forecast?latitude='+lats.join(',')+'&longitude='+lons.join(',')+'&current='+vars+'&timezone=auto',{signal:gridAbort.signal}).then(function(r){if(!r.ok)throw Error('model grid');return r.json();}).then(function(data){if(request!==gridRequest||layer==='rain')return;if(!Array.isArray(data))data=[data];var next=L.layerGroup();data.forEach(function(item,i){var v=item.current||{},value=v[key];if(typeof value==='number'&&isFinite(value)){var c=color(value);L.circleMarker([lats[i],lons[i]],{radius:22,stroke:false,fillColor:c,fillOpacity:.24,renderer:L.canvas({padding:.5})}).addTo(next);}});if(gridLayer)map.removeLayer(gridLayer);gridLayer=next;gridLayer.addTo(map);document.getElementById('source').textContent='Open-Meteo model estimate · smoothed grid · not observed radar';}).catch(function(error){if(error.name!=='AbortError'&&request===gridRequest)document.getElementById('source').textContent='Model layer temporarily unavailable';});}
function scheduleGrid(){if(gridTimer)clearTimeout(gridTimer);gridTimer=setTimeout(loadGrid,420);}
map.on('moveend',function(){if(layer!=='rain')scheduleGrid();});
window.atmosSetLayer=function(value){layer=value;stop();updateLegend();if(value==='rain'){gridRequest++;if(gridTimer)clearTimeout(gridTimer);if(gridAbort)gridAbort.abort();if(gridLayer)map.removeLayer(gridLayer);if(radar)radar.addTo(map);document.getElementById('source').textContent='Observed radar imagery · recent past only';}else{if(radar)map.removeLayer(radar);loadGrid();document.getElementById('source').textContent='Open-Meteo model estimate · not observed radar';}};updateLegend();
function applyFeed(data,source,maxZoom,includeNowcast){var now=Math.floor(Date.now()/1000),radarData=data.radar||{},past=radarData.past||[],future=includeNowcast?(radarData.nowcast||[]):[];frames=past.concat(future).filter(function(f){return f&&typeof f.time==='number'&&typeof f.path==='string'&&f.time>=now-7200;}).map(function(f){return {time:f.time,path:f.path,host:data.host,forecast:f.time>now};});frames.sort(function(a,b){return a.time-b.time;});if(!frames.length)throw Error('No usable radar frames');radarMaxZoom=maxZoom;map.setMaxZoom(maxZoom);document.getElementById('frame').max=frames.length-1;var observed=-1;for(var i=0;i<frames.length;i++){if(!frames[i].forecast)observed=i;}index=observed>=0?observed:0;setTime();document.getElementById('source').textContent=source+(future.length?' · observed + short-range nowcast':' · recent observations')+' · max zoom '+maxZoom;}
function loadRadar(){var request=++radarRequest;if(radarAbort)radarAbort.abort();radarAbort=new AbortController();var signal=radarAbort.signal;document.getElementById('time').textContent='Loading radar…';fetch('https://api.librewxr.net/public/weather-maps.json',{signal:signal}).then(function(r){if(!r.ok)throw Error('LibreWXR feed');return r.json();}).then(function(data){if(request!==radarRequest)return;applyFeed(data,'LibreWXR',12,true);}).catch(function(error){if(error.name==='AbortError'||request!==radarRequest)return;fetch('https://api.rainviewer.com/public/weather-maps.json',{signal:signal}).then(function(r){if(!r.ok)throw Error('RainViewer feed');return r.json();}).then(function(data){if(request===radarRequest)applyFeed(data,'RainViewer fallback',7,false);}).catch(function(fallbackError){if(fallbackError.name==='AbortError'||request!==radarRequest)return;document.getElementById('time').textContent='Radar unavailable';document.getElementById('source').textContent='Both radar providers are unavailable. Check your connection and retry.';});});}
window.atmosRefreshRadar=loadRadar;loadRadar();
})();
</script></body></html>
""".replace("$latitude", latitude.toString())
        .replace("$longitude", longitude.toString())
        .replace("$place", place)
}
