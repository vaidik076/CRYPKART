const hre = require("hardhat");

async function main() {
    const Crypkart = await hre.ethers.getContractFactory("Crypkart");
    const crypkart = await Crypkart.deploy();

    await crypkart.waitForDeployment();
    console.log("🚀 Crypkart deployed to:", crypkart.target);
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
