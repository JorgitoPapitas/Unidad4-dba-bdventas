// LAB 4.3 Diseño y evaluación de índices (MongoDB)
load("lib.js");
var f1 = { idcliente: 101 };
var f2 = { estado: "Pagada", fecha_venta: { $gte: ISODate("2025-03-01"), $lt: ISODate("2025-04-01") } };

print("===== 1. ANTES (sin índices) =====");
resumen("Búsqueda por cliente", dbv.ventas.find(f1));
resumen("Búsqueda por estado + fecha", dbv.ventas.find(f2));

print("===== 2. Costo de escritura: 20,000 inserts SIN índices extra vs CON 5 índices =====");
dbv.ventas_t1.drop(); dbv.ventas_t2.drop();
dbv.ventas_t2.createIndex({ idcliente: 1 });
dbv.ventas_t2.createIndex({ estado: 1, fecha_venta: -1 });
dbv.ventas_t2.createIndex({ importe: 1 });
dbv.ventas_t2.createIndex({ ciudad: 1 });
dbv.ventas_t2.createIndex({ fecha_venta: 1 });
var a = gen(20000), b = gen(20000);
var t = Date.now(); dbv.ventas_t1.insertMany(a); var ms1 = Date.now() - t;
t = Date.now(); dbv.ventas_t2.insertMany(b); var ms2 = Date.now() - t;
print("20,000 inserts SIN índices extra: " + ms1 + " ms | CON 5 índices: " + ms2 + " ms");

print("===== 3. Crear índice simple y compuesto en ventas =====");
dbv.ventas.createIndex({ idcliente: 1 });
dbv.ventas.createIndex({ estado: 1, fecha_venta: -1 });

print("===== 4. DESPUÉS (con índices) =====");
resumen("Búsqueda por cliente", dbv.ventas.find(f1));
resumen("Búsqueda por estado + fecha", dbv.ventas.find(f2));
resumen("Búsqueda por cliente con proyección (consulta cubierta)", dbv.ventas.find(f1, { idcliente: 1, _id: 0 }));

print("===== 5. Índices, tamaño y uso =====");
printjson(dbv.ventas.getIndexes().map(function (i) { return i.name; }));
tam("ventas");
printjson(dbv.ventas.aggregate([{ $indexStats: {} }]).toArray().map(function (i) { return { name: i.name, ops: i.accesses.ops }; }));

dbv.ventas_t1.drop(); dbv.ventas_t2.drop();
print("(tablas de prueba eliminadas)");
