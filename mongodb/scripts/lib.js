// Funciones auxiliares compartidas. Ejecutar los scripts DESDE mongodb/scripts
var dbv = db.getSiblingDB("BDventas");

function gen(n) {
  var estados = ["Pagada", "Pendiente"];
  var ciudades = ["Culiacan", "Los Mochis", "Guasave", "Guamuchil", "Mazatlan"];
  var base = new Date("2025-01-01T00:00:00Z").getTime();
  var out = [];
  for (var i = 0; i < n; i++) {
    out.push({
      idcliente: Math.floor(Math.random() * 2000) + 1,
      fecha_venta: new Date(base + Math.floor(Math.random() * 699) * 86400000),
      importe: Math.round((Math.random() * 14950 + 50) * 100) / 100,
      estado: estados[Math.floor(Math.random() * 2)],
      ciudad: ciudades[Math.floor(Math.random() * 5)]
    });
  }
  return out;
}

// Imprime en una línea: plan, tiempo, claves/documentos examinados y devueltos
function resumen(titulo, cursor) {
  var ex = cursor.explain("executionStats");
  var p = ex.queryPlanner.winningPlan; p = p.queryPlan || p;
  var st = [];
  while (p) { st.push(p.stage); p = p.inputStage || (p.inputStages && p.inputStages[0]); }
  var e = ex.executionStats;
  print(titulo + "\n   plan: " + st.join(" > ") + " | ms: " + e.executionTimeMillis +
        " | keysExaminadas: " + e.totalKeysExamined + " | docsExaminados: " + e.totalDocsExamined +
        " | devueltos: " + e.nReturned);
}

function tam(coll) {
  var s = dbv.getCollection(coll).aggregate([{ $collStats: { storageStats: {} } }]).toArray()[0].storageStats;
  print(coll + " -> docs: " + s.count + " | datos MB: " + (s.size / 1048576).toFixed(2) +
        " | índices MB: " + (s.totalIndexSize / 1048576).toFixed(2));
  printjson(s.indexSizes);
}
