const hre = require("hardhat");

async function main() {
  const [deployer] = await hre.ethers.getSigners();

  console.log("Deploying Membership Platform contract with account:", deployer.address);

  const MembershipPlatform = await hre.ethers.getContractFactory("MembershipPlatform");
  const membershipPlatform = await MembershipPlatform.deploy();

  await membershipPlatform.deployed();

  console.log("Membership Platform deployed to:", membershipPlatform.address);
}

main()
  .then(() => process.exit(0))
  .catch(error => {
    console.error(error);
    process.exit(1);
  });
