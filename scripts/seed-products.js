const hre = require("hardhat");

async function main() {
  const address = process.env.CONTRACT_ADDRESS || "0x5FbDB2315678afecb367f032d93F642f64180aa3";
  const [seller] = await hre.ethers.getSigners();

  const crypkart = await hre.ethers.getContractAt("Crypkart", address);
  console.log("Using contract:", await crypkart.getAddress());
  console.log("Seller:", seller.address);

  // Register seller if needed
  const isSeller = await crypkart.isSeller(seller.address);
  if (!isSeller) {
    console.log("Registering seller...");
    const tx = await crypkart.connect(seller).registerSeller();
    await tx.wait();
  } else {
    console.log("Seller already registered");
  }

  // List a product if none exist
  const count = await crypkart.getProductCount();
  if (count === 0n) {
    console.log("Listing sample product...");
    const price = hre.ethers.parseEther("0.05");
    const tx = await crypkart.listProduct(
      "Ethereum Name Service",
      "Domains",
      "https://via.placeholder.com/400x300?text=ENS",
      price
    );
    await tx.wait();
    console.log("Sample product listed.");
  } else {
    console.log("Products already exist:", count.toString());
  }

  const products = await crypkart.getAllProducts();
  const formatted = products.map(p => ({ id: p.id.toString(), name: p.name, price: hre.ethers.formatEther(p.price), seller: p.seller, isSold: p.isSold }));
  console.log("Products:", formatted);
}

main().catch((e) => { console.error(e); process.exit(1); });
