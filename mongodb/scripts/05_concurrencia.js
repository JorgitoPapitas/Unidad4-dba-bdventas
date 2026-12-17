// LAB 4.5 Concurrencia en MongoDB: $inc atómico con DOS clientes a la vez
// Abre DOS terminales en mongodb/scripts y ejecuta en ambas, lo más junto posible:
//    mongosh --file 05_concurrencia.js
// Cada cliente resta 1 al stock 1000 veces. Con $inc atómico, el stock final debe ser 10000 - 2000 = 8000.
// Para repetir la prueba:  mongosh --eval 'db.getSiblingDB("BDventas").contadores.deleteOne({_id:"stock_p1"})'
load("lib.js");
dbv.contadores.updateOne({ _id: "stock_p1" }, { $setOnInsert: { stock: 10000 } }, { upsert: true });
for (var i = 0; i < 1000; i++) { dbv.contadores.updateOne({ _id: "stock_p1" }, { $inc: { stock: -1 } }); }
print("Cliente terminó. Stock actual:");
printjson(dbv.contadores.findOne({ _id: "stock_p1" }));
// Cuando terminen LOS DOS clientes, ejecuta otra vez para confirmar el stock final = 8000
