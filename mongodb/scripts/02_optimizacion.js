// LAB 4.2 Optimización de consultas (MongoDB) - 50,000 documentos
load("lib.js");
print("===== ANTES (sin índices adicionales) =====");
resumen("A) estado + idcliente", dbv.ventas.find({ estado: "Pagada", idcliente: 101 }));
resumen("B) rango de fechas, documento completo",
  dbv.ventas.find({ fecha_venta: { $gte: ISODate("2025-03-01"), $lt: ISODate("2025-04-01") } }));
print("===== REESCRITURA: mismo filtro + proyección de campos necesarios =====");
resumen("C) rango de fechas, proyección {idcliente, importe}",
  dbv.ventas.find({ fecha_venta: { $gte: ISODate("2025-03-01"), $lt: ISODate("2025-04-01") } },
                  { idcliente: 1, importe: 1, _id: 0 }));
print("===== Estadísticas (MongoDB no tiene ANALYZE: las estadísticas las mantiene el motor) =====");
tam("ventas");
print("===== Paginación por clave =====");
var primero = dbv.ventas.find({}, { _id: 1 }).sort({ _id: 1 }).skip(1000).limit(1).toArray()[0]._id;
resumen("D) paginación por _id", dbv.ventas.find({ _id: { $gt: primero } }).sort({ _id: 1 }).limit(100));
print("(El beneficio fuerte aparece en 03_indices.js, cuando se crean los índices)");
