const { ethers } = require("hardhat");

async function main() {
    const contractAddress = "0x5FbDB2315678afecb367f032d93F642f64180aa3"; // update when redeploying
    const Crypkart = await ethers.getContractFactory("Crypkart");
    const crypkart = await Crypkart.attach(contractAddress);

    const [seller, buyer] = await ethers.getSigners();

    console.log("Seller address:", seller.address);
    console.log("Buyer address:", buyer.address);

    // Helper: safe registration
    async function tryRegister(txFunc, name) {
        try {
            const tx = await txFunc();
            await tx.wait();
            console.log(`${name} registered!`);
        } catch (err) {
            if (err.message.includes("Already registered")) {
                console.log(`${name} already registered, skipping...`);
            } else {
                throw err;
            }
        }
    }

    // Register seller & buyer
    await tryRegister(() => crypkart.connect(seller).registerSeller(), "Seller");
    await tryRegister(() => crypkart.connect(buyer).registerBuyer(), "Buyer");

    // Fetch existing products
    let products = await crypkart.getAllProducts();
    let productId;

    if (products.length === 0) {
        // If no products, list one
        const price = ethers.parseEther("0.01");
        const listTx = await crypkart.connect(seller).listProduct(
            "Phone",
            "Electronics",
            "ipfs://sample-image-link",
            price
        );
        await listTx.wait();
        console.log("Product listed!");
        productId = 1; // first product
    } else {
        // Use the first product
        productId = products[0].id;
        console.log("Using existing product with id:", productId.toString());
    }

    // Re-fetch products to check status
    products = await crypkart.getAllProducts();
    const product = products.find(p => p.id.toString() === productId.toString());

    // Buy only if not already sold
    if (!product.isSold) {
        const buyTx = await crypkart.connect(buyer).buyProduct(productId, { value: product.price });
        await buyTx.wait();
        console.log("Product purchased!");
    } else {
        console.log("Product already sold, skipping purchase...");
    }

    // Fetch all products again (final state)
    products = await crypkart.getAllProducts();

    const formatted = products.map(p => ({
        id: p.id.toString(),
        name: p.name,
        category: p.category,
        image: p.image,
        priceETH: ethers.formatEther(p.price),
        seller: p.seller,
        isSold: p.isSold
    }));

    console.log("All products:", JSON.stringify(formatted, null, 2));
}

main()
    .then(() => process.exit(0))
    .catch(err => {
        console.error(err);
        process.exit(1);
    });
