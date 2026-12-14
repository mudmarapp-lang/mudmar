const { MongoClient } = require('mongodb');

async function run() {
  const uri = 'mongodb://localhost:27017/growth-world';
  const client = new MongoClient(uri);

  try {
    await client.connect();
    const db = client.db('growth-world');
    const usersCollection = db.collection('users');

    const result = await usersCollection.updateMany(
      { role: 'gym_owner' },
      { $set: { role: 'owner' } }
    );

    console.log(`Updated ${result.modifiedCount} user(s) from 'gym_owner' to 'owner'.`);
  } catch (error) {
    console.error('Error updating users:', error);
  } finally {
    await client.close();
  }
}

run();
