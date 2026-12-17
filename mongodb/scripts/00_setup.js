// Setup MongoDB: 50,000 documentos equivalentes a la tabla ventas de PostgreSQL
// Ejecutar:  cd mongodb/scripts  &&  mongosh --file 00_setup.js
load("lib.js");
print("Versión MongoDB: " + db.version());
dbv.ventas.drop();
for (var i = 0; i < 5; i++) { dbv.ventas.insertMany(gen(10000)); }
print("Total documentos: " + dbv.ventas.countDocuments());
printjson(dbv.ventas.aggregate([{ $group: { _id: "$ciudad", total_ventas: { $sum: 1 } } }, { $sort: { _id: 1 } }]).toArray());
printjson(dbv.ventas.find().limit(3).toArray());
