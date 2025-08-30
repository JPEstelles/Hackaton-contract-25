require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

module.exports = {
  solidity: "0.8.20",
  networks: {
    sepolia: {
      url: process.env.INFURA_API_KEY,       // tu RPC de Sepolia
      accounts: [process.env.PRIVATE_KEY],    // private key de la wallet
    },
  },
};