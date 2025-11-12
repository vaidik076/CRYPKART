// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title CrypKart Marketplace
 * @dev A decentralized marketplace for buying and selling products using Ethereum
 * @notice This contract implements security best practices including reentrancy protection and input validation
 */
contract Crypkart {
    address public owner;

    struct Product {
        uint id;
        string name;
        string category;
        string image;
        uint price; // in wei
        address payable seller;
        bool isSold;
    }

    uint public productCount;
    mapping(uint => Product) public products;

    // User roles
    mapping(address => bool) public isSeller;
    mapping(address => bool) public isBuyer;

    // Reentrancy guard
    bool private locked;

    // Events
    event ProductListed(uint indexed id, string name, uint price, address indexed seller);
    event ProductPurchased(uint indexed id, address indexed buyer, address indexed seller, uint price);
    event SellerRegistered(address indexed seller);
    event BuyerRegistered(address indexed buyer);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    // Modifiers
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }

    modifier nonReentrant() {
        require(!locked, "Reentrant call detected");
        locked = true;
        _;
        locked = false;
    }

    modifier validAddress(address _addr) {
        require(_addr != address(0), "Invalid address");
        _;
    }

    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    /**
     * @dev Register as a seller in the marketplace
     * @notice Users must register as sellers before listing products
     */
    function registerSeller() public {
        require(!isSeller[msg.sender], "Already registered as seller");
        require(!isBuyer[msg.sender], "Already registered as buyer");
        isSeller[msg.sender] = true;
        emit SellerRegistered(msg.sender);
    }

    /**
     * @dev Register as a buyer in the marketplace
     * @notice Users must register as buyers before making purchases
     */
    function registerBuyer() public {
        require(!isBuyer[msg.sender], "Already registered as buyer");
        require(!isSeller[msg.sender], "Already registered as seller");
        isBuyer[msg.sender] = true;
        emit BuyerRegistered(msg.sender);
    }

    /**
     * @dev List a new product for sale
     * @param _name Name of the product
     * @param _category Category of the product
     * @param _image IPFS hash or URL of the product image
     * @param _price Price in wei
     * @notice Only registered sellers can list products
     */
    function listProduct(
        string memory _name,
        string memory _category,
        string memory _image,
        uint _price
    ) public {
        require(isSeller[msg.sender], "Only sellers can list products");
        require(_price > 0, "Price must be greater than 0");
        require(bytes(_name).length > 0, "Product name cannot be empty");
        require(bytes(_category).length > 0, "Category cannot be empty");
        require(bytes(_image).length > 0, "Image URL cannot be empty");

        // Prevent overflow
        require(productCount < type(uint).max, "Maximum number of products reached");
        
        productCount++;
        products[productCount] = Product(
            productCount,
            _name,
            _category,
            _image,
            _price,
            payable(msg.sender),
            false
        );

        emit ProductListed(productCount, _name, _price, msg.sender);
    }

    /**
     * @dev Purchase a product
     * @param _id ID of the product to purchase
     * @notice Buyers can purchase products by sending the required ETH
     */
    function buyProduct(uint _id) public payable nonReentrant {
        require(isBuyer[msg.sender], "Only buyers can purchase products");
        require(_id > 0 && _id <= productCount, "Product does not exist");
        
        Product storage product = products[_id];
        
        require(!product.isSold, "Product already sold");
        require(msg.value >= product.price, "Insufficient payment");
        require(product.seller != msg.sender, "Cannot buy your own product");
        require(product.seller != address(0), "Invalid seller address");

        // Mark as sold before external calls (checks-effects-interactions pattern)
        product.isSold = true;
        
        // Transfer payment to seller (using call with reentrancy protection)
        (bool success, ) = product.seller.call{value: product.price}("");
        require(success, "Transfer to seller failed");
        
        // Refund excess payment to buyer
        uint refund = msg.value - product.price;
        if (refund > 0) {
            (success, ) = payable(msg.sender).call{value: refund}("");
            require(success, "Refund to buyer failed");
        }
        
        emit ProductPurchased(_id, msg.sender, product.seller, product.price);
    }

    /**
     * @dev Get all products with pagination
     * @param offset Starting index (0-based)
     * @param limit Maximum number of items to return
     * @return Array of products
     */
    function getProducts(uint offset, uint limit) public view returns (Product[] memory) {
        require(limit > 0 && limit <= 100, "Invalid limit");
        require(offset < productCount, "Offset out of bounds");
        
        uint end = offset + limit;
        if (end > productCount) {
            end = productCount;
        }
        
        uint resultCount = end - offset;
        Product[] memory items = new Product[](resultCount);
        
        for (uint i = 0; i < resultCount; i++) {
            items[i] = products[offset + i + 1]; // +1 because products are 1-indexed
        }
        
        return items;
    }
    
    /**
     * @dev Get total number of products
     * @return Total product count
     */
    function getProductCount() public view returns (uint) {
        return productCount;
    }
    
    /**
     * @dev Transfer contract ownership
     * @param newOwner Address of the new owner
     */
    function transferOwnership(address newOwner) public onlyOwner validAddress(newOwner) {
        require(newOwner != address(0), "New owner cannot be zero address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
    
    /**
     * @dev Withdraw any ETH sent to the contract (only owner)
     */
    function withdraw() external onlyOwner {
        uint balance = address(this).balance;
        require(balance > 0, "No balance to withdraw");
        
        (bool success, ) = owner.call{value: balance}("");
        require(success, "Withdrawal failed");
    }
    
    // Fallback function to receive ETH
    receive() external payable {}
    
    // Return all products (view helper for frontends)
    function getAllProducts() public view returns (Product[] memory) {
        if (productCount == 0) {
            return new Product[](0);
        }
        Product[] memory items = new Product[](productCount);
        for (uint i = 0; i < productCount; i++) {
            items[i] = products[i + 1];
        }
        return items;
    }
    
    // Fallback function for when no other function matches
    fallback() external payable {
        revert("Invalid function call");
    }
}
