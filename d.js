// MongoDB database and collection sizing report
// Run with:
// mongosh "mongodb://user:pass@hostname:27017/admin" d.js --quiet

var excludedDbs = ["admin", "local", "config"];

var databases = db.adminCommand("listDatabases").databases
    .filter(function(dbInfo) {
        return !excludedDbs.includes(dbInfo.name);
    });

print("All Databases Summary");
print("Database,Size MB,Size GB");

databases.forEach(function(dbInfo) {
    var dbInstance = db.getSiblingDB(dbInfo.name);
    var dbStats = dbInstance.runCommand({ dbStats: 1 });

    var sizeBytes = dbStats.dataSize || 0;

    print(
        dbInfo.name + "," +
        (sizeBytes / (1024 * 1024)).toFixed(2) + "," +
        (sizeBytes / (1024 * 1024 * 1024)).toFixed(2)
    );
});

print("");
print("Top 5 Collections Per Database");

databases.forEach(function(dbInfo) {
    var dbInstance = db.getSiblingDB(dbInfo.name);
    var collections = dbInstance.getCollectionNames();
    var collectionStats = [];

    collections.forEach(function(collectionName) {
        var stats = dbInstance.runCommand({ collStats: collectionName });
        var sizeBytes = stats.size || 0;

        collectionStats.push({
            name: collectionName,
            size: sizeBytes
        });
    });

    collectionStats.sort(function(a, b) {
        return b.size - a.size;
    });

    print("");
    print("Database: " + dbInfo.name);
    print("Collection Name,Size MB,Size GB");

    collectionStats.slice(0, 5).forEach(function(col) {
        print(
            col.name + "," +
            (col.size / (1024 * 1024)).toFixed(2) + "," +
            (col.size / (1024 * 1024 * 1024)).toFixed(2)
        );
    });
});
