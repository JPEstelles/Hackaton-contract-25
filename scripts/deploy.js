require("dotenv").config();
const hre = require("hardhat");

async function main() {
  const oracle = process.env.ORACLE_ADDRESS;
  const serviceProvider = process.env.SERVICE_PROVIDER_ADDRESS;

  if (!oracle || !serviceProvider) {
    throw new Error("Debes definir ORACLE_ADDRESS y SERVICE_PROVIDER_ADDRESS en .env");
  }

  const MicropaymentService = await hre.ethers.getContractFactory("MicropaymentService");

  const contrato = await MicropaymentService.deploy(oracle, serviceProvider);

  await contrato.waitForDeployment();

  console.log("Contrato desplegado en:", contrato.target);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });

