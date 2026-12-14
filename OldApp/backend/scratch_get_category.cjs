const { MongoClient } = require('mongodb');

async function run() {
  const uri = 'mongodb://localhost:27017/growth-world';
  const client = new MongoClient(uri);

  try {
    await client.connect();
    const db = client.db('growth-world');
    const categories = await db.collection('categories').find().limit(1).toArray();
    console.log('Category ID:', categories[0]?._id);
  } catch (error) {
    console.error('Error:', error);
  } finally {
    await client.close();
  }
}

run();
