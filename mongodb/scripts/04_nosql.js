// LAB 4.4 Diseño documental y agregaciones (MongoDB)
load("lib.js");
print("===== 1. Índice compuesto + consulta filtrada y ordenada =====");
dbv.ventas.createIndex({ estado: 1, fecha_venta: -1 });
resumen("find estado=Pagada sort fecha desc", dbv.ventas.find({ estado: "Pagada" }).sort({ fecha_venta: -1 }));

print("===== 2. Pipeline: ventas agrupadas por cliente (top 10) =====");
var pipeline = [
  { $match: { estado: "Pagada" } },
  { $group: { _id: "$idcliente", totalVentas: { $sum: "$importe" }, operaciones: { $sum: 1 } } },
  { $sort: { totalVentas: -1 } },
  { $limit: 10 }
];
var t = Date.now();
var r = dbv.ventas.aggregate(pipeline).toArray();
print("Tiempo del pipeline: " + (Date.now() - t) + " ms");
printjson(r);

print("===== 3. Dos diseños de documento =====");
dbv.clientes.drop(); dbv.ventas_ref.drop(); dbv.ventas_desn.drop();
// (a) REFERENCIADO: la venta guarda solo el id del cliente y de los productos
dbv.clientes.insertOne({ _id: 101, nombre: "Cliente 101", ciudad: "Culiacan" });
dbv.ventas_ref.insertOne({ idcliente: 101, fecha_venta: new Date("2026-01-10"), estado: "Pagada",
  importe: 850, items: [{ idproducto: 1, cantidad: 2 }] });
// (b) DESNORMALIZADO: la venta incrusta los datos del cliente y del producto
dbv.ventas_desn.insertOne({ cliente: { id: 101, nombre: "Cliente 101", ciudad: "Culiacan" },
  fecha_venta: new Date("2026-01-10"), estado: "Pagada", importe: 850,
  items: [{ producto: { id: 1, nombre: "Mouse", precio: 425 }, cantidad: 2 }] });

print("--- Lectura referenciada (requiere $lookup = 2 colecciones) ---");
printjson(dbv.ventas_ref.aggregate([{ $match: { idcliente: 101 } },
  { $lookup: { from: "clientes", localField: "idcliente", foreignField: "_id", as: "cliente" } }]).toArray());
print("--- Lectura desnormalizada (1 sola consulta) ---");
printjson(dbv.ventas_desn.find({ "cliente.id": 101 }).toArray());
print("--- Riesgo de la desnormalizada: si el cliente cambia de nombre hay que actualizar todas sus ventas ---");
printjson(dbv.ventas_desn.updateMany({ "cliente.id": 101 }, { $set: { "cliente.nombre": "Cliente 101 (editado)" } }));
