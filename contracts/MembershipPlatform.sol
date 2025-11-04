// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract MembershipPlatform is ERC721, Ownable, ReentrancyGuard {
    struct Membership {
        uint256 id;
        string name;
        string description;
        uint256 price;
        uint256 duration;
        uint256 benefits;
        bool isActive;
        uint256 totalMembers;
    }

    struct Member {
        address memberAddress;
        uint256 membershipId;
        uint256 startTime;
        uint256 endTime;
        bool isActive;
    }

    mapping(uint256 => Membership) public memberships;
    mapping(address => Member) public members;
    mapping(uint256 => uint256) public membershipCount;
    
    uint256 public membershipTypeCount;
    uint256 public constant PLATFORM_FEE_PERCENTAGE = 5; // 5%

    event MembershipTypeCreated(uint256 indexed membershipId, string name, uint256 price, uint256 duration);
    event MembershipPurchased(address indexed member, uint256 indexed membershipId, uint256 endTime);
    event MembershipRenewed(address indexed member, uint256 indexed membershipId, uint256 newEndTime);
    event MembershipExpired(address indexed member, uint256 indexed membershipId);

    constructor() ERC721("Membership", "MEMBER") Ownable(msg.sender) {}

    function createMembershipType(
        string memory name,
        string memory description,
        uint256 price,
        uint256 duration,
        uint256 benefits
    ) external onlyOwner returns (uint256) {
        require(bytes(name).length > 0, "Name required");
        require(price > 0, "Price must be greater than 0");
        require(duration > 0, "Duration must be greater than 0");

        membershipTypeCount++;
        memberships[membershipTypeCount] = Membership({
            id: membershipTypeCount,
            name: name,
            description: description,
            price: price,
            duration: duration,
            benefits: benefits,
            isActive: true,
            totalMembers: 0
        });

        emit MembershipTypeCreated(membershipTypeCount, name, price, duration);
        return membershipTypeCount;
    }

    function purchaseMembership(uint256 membershipId) external payable nonReentrant returns (uint256) {
        Membership storage membership = memberships[membershipId];
        require(membership.isActive, "Membership type not active");
        require(msg.value >= membership.price, "Insufficient payment");
        require(!members[msg.sender].isActive, "Already a member");

        uint256 endTime = block.timestamp + membership.duration;
        
        members[msg.sender] = Member({
            memberAddress: msg.sender,
            membershipId: membershipId,
            startTime: block.timestamp,
            endTime: endTime,
            isActive: true
        });

        membership.totalMembers++;
        membershipCount[membershipId]++;

        // Calculate fees
        uint256 platformFee = (msg.value * PLATFORM_FEE_PERCENTAGE) / 100;
        uint256 ownerAmount = msg.value - platformFee;

        // Distribute payments
        payable(owner()).transfer(platformFee);

        // Mint NFT membership card
        uint256 tokenId = membershipId * 10000 + membershipCount[membershipId];
        _safeMint(msg.sender, tokenId);

        emit MembershipPurchased(msg.sender, membershipId, endTime);
        return tokenId;
    }

    function renewMembership(uint256 membershipId) external payable nonReentrant {
        Membership storage membership = memberships[membershipId];
        Member storage member = members[msg.sender];
        
        require(member.membershipId == membershipId, "Not a member of this type");
        require(msg.value >= membership.price, "Insufficient payment");

        uint256 newEndTime = member.endTime + membership.duration;
        member.endTime = newEndTime;

        // Calculate fees
        uint256 platformFee = (msg.value * PLATFORM_FEE_PERCENTAGE) / 100;
        uint256 ownerAmount = msg.value - platformFee;

        // Distribute payments
        payable(owner()).transfer(platformFee);

        emit MembershipRenewed(msg.sender, membershipId, newEndTime);
    }

    function checkMembershipStatus(address memberAddress) external view returns (
        bool isActive,
        uint256 membershipId,
        uint256 endTime
    ) {
        Member storage member = members[memberAddress];
        bool active = member.isActive && block.timestamp <= member.endTime;
        return (
            active,
            member.membershipId,
            member.endTime
        );
    }

    function expireMembership(address memberAddress) external {
        Member storage member = members[memberAddress];
        require(member.isActive, "Not a member");
        require(block.timestamp > member.endTime, "Membership not expired");

        member.isActive = false;
        emit MembershipExpired(memberAddress, member.membershipId);
    }

    function getMembershipType(uint256 membershipId) external view returns (
        uint256 id,
        string memory name,
        string memory description,
        uint256 price,
        uint256 duration,
        uint256 benefits,
        bool isActive,
        uint256 totalMembers
    ) {
        Membership storage membership = memberships[membershipId];
        return (
            membership.id,
            membership.name,
            membership.description,
            membership.price,
            membership.duration,
            membership.benefits,
            membership.isActive,
            membership.totalMembers
        );
    }

    function getMember(address memberAddress) external view returns (
        address member,
        uint256 membershipId,
        uint256 startTime,
        uint256 endTime,
        bool isActive
    ) {
        Member storage m = members[memberAddress];
        return (
            m.memberAddress,
            m.membershipId,
            m.startTime,
            m.endTime,
            m.isActive && block.timestamp <= m.endTime
        );
    }

    function getMembershipCount(uint256 membershipId) external view returns (uint256) {
        return membershipCount[membershipId];
    }

    function getTotalMembershipTypes() external view returns (uint256) {
        return membershipTypeCount;
    }

    function withdrawFees() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
}
