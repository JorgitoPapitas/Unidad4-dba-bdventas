// LAB 4.1 Diagnóstico inicial (MongoDB)
load("lib.js");
resumen("Consulta por cliente (SIN índice)", dbv.ventas.find({ idcliente: 101 }));
print("--- opcounters (throughput acumulado) ---");
printjson(dbv.serverStatus().opcounters);
print("--- conexiones ---");
printjson(dbv.serverStatus().connections);
print("--- memoria ---");
printjson(dbv.serverStatus().mem);
var w = dbv.serverStatus().wiredTiger.cache;
print("WiredTiger cache bytes en uso: " + w["bytes currently in the cache"] + " / máximo: " + w["maximum bytes configured"]);
print("--- tamaño de la base (MB) ---");
printjson(dbv.runCommand({ dbStats: 1, scale: 1048576 }));
print("--- operaciones activas ---");
printjson(dbv.currentOp({ active: true }).inprog.map(function (o) { return { op: o.op, ns: o.ns, secs: o.secs_running }; }));
