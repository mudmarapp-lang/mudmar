const { MongoClient } = require('mongodb');

async function run() {
  const uri = 'mongodb://localhost:27017/growth-world';
  const client = new MongoClient(uri);

  try {
    await client.connect();
    const db = client.db('growth-world');
    const listings = await db.collection('listings').find().toArray();
    console.log(JSON.stringify(listings, null, 2));
  } catch (error) {
    console.error('Error:', error);
  } finally {
    await client.close();
  }
}

run();
