require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

module.exports = {
  solidity: {
    version: "0.8.28",   // ✅ supports both Crypkart.sol & Lock.sol
  },
  networks: {
    localhost: {
      url: "http://127.0.0.1:8545",
    },
    ...(process.env.ALCHEMY_API_URL && process.env.PRIVATE_KEY ? {
      amoy: {
        url: process.env.ALCHEMY_API_URL,
        accounts: [process.env.PRIVATE_KEY],
      },
    } : {}),
    ...(process.env.SEPOLIA_ALCHEMY_API_URL && process.env.SEPOLIA_PRIVATE_KEY ? {
      sepolia: {
        url: process.env.SEPOLIA_ALCHEMY_API_URL,
        accounts: [process.env.SEPOLIA_PRIVATE_KEY],
      },
    } : {}),
  },
};
