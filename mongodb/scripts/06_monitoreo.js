// LAB 4.6 Tablero y diagnóstico (MongoDB)
load("lib.js");
print("===== Throughput: ops/s (muestra de dos lecturas) =====");
var a = dbv.serverStatus().opcounters, t0 = Date.now();
for (var i = 0; i < 300; i++) { dbv.ventas.findOne({ idcliente: i + 1 }); }   // carga controlada
var b = dbv.serverStatus().opcounters, seg = (Date.now() - t0) / 1000;
print("queries/s: " + ((b.query - a.query) / seg).toFixed(1) + " | commands/s: " + ((b.command - a.command) / seg).toFixed(1));
print("===== Conexiones =====");
printjson(dbv.serverStatus().connections);
print("===== Tamaño base/colección =====");
printjson(dbv.runCommand({ dbStats: 1, scale: 1048576 }));
tam("ventas");
print("===== Consulta lenta simulada + Profiler =====");
dbv.setProfilingLevel(1, { slowms: 5 });
dbv.ventas.find({ importe: { $gt: 14000 } }).sort({ importe: -1 }).toArray();   // sin índice en importe
dbv.system.profile.find({ ns: "BDventas.ventas" }).sort({ ts: -1 }).limit(3).forEach(function (d) {
  printjson({ op: d.op, ms: d.millis, docsExaminados: d.docsExamined, plan: d.planSummary });
});
dbv.setProfilingLevel(0);
print("===== Validación de colección (equivalente a DBCC) =====");
var v = dbv.runCommand({ validate: "ventas" });
print("válida: " + v.valid + " | registros: " + v.nrecords + " | índices: " + v.nIndexes);
print("===== Operaciones en curso =====");
printjson(dbv.currentOp({ active: true }).inprog.map(function (o) { return { op: o.op, ns: o.ns, secs: o.secs_running }; }));
