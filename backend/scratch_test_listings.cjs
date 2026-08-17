const mongoose = require('mongoose');
const { Listing } = require('./src/modules/listings/listing.model.js');
const { Category } = require('./src/modules/categories/category.model.js');
const { getOwnerListings } = require('./src/modules/dashboard/dashboard.service.js');

async function run() {
  const uri = 'mongodb://localhost:27017/growth-world';
  await mongoose.connect(uri);
  try {
    const listings = await getOwnerListings('6a66ae24a95d007674061f19');
    console.log(JSON.stringify(listings, null, 2));
  } catch (err) {
    console.error(err);
  } finally {
    await mongoose.disconnect();
  }
}

run();
