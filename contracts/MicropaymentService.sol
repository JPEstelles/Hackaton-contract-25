// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

contract MicropaymentService {
    // --- Roles & config ---
    address public immutable owner;
    address public serviceProvider;
    address public oracle;

    bool public paused;

    uint256 public minDeposit = 0.00001 ether;

    // --- Session (única sesión global) ---
    address public currentuser;
    uint256 public deposit;
    uint256 public unitprice;       // precio por unidad en wei
    uint256 public unitsconsumed;   // unidades acumuladas
    uint256 public totalcost;       // cost = unitsconsumed * unitprice
    bool    public Issessionactive;
    uint256 public sessionStartTime;

    // --- Stats ---
    uint256 public totalsessions;
    uint256 public totalEarnings;

    // --- Reentrancy lock (global) ---
    bool private _entered;

    // --- Events ---
    event SessionStarted(address indexed user, uint256 deposit, uint256 unitPrice, uint256 timestamp, string message);
    event UsageReported(uint256 unitsAdded, uint256 totalUnitsConsumed, uint256 totalCost, uint256 timestamp, string message);
    event SessionClosed(address indexed user, uint256 totalCost, uint256 refund, uint256 providerEarnings, uint256 timestamp, string message);
    event SessionCancelled(address indexed user, uint256 refundAmount, uint256 timestamp, string message);

    event OracleUpdated(address indexed oldOracle, address indexed newOracle);
    event ServiceProviderUpdated(address indexed oldProvider, address indexed newProvider);
    event MinDepositUpdated(uint256 oldMinDeposit, uint256 newMinDeposit);
    event Paused(address indexed by);
    event Unpaused(address indexed by);
    event DepositToppedUp(address indexed user, uint256 amount, uint256 newDeposit);

    // --- Modifiers ---
    modifier onlyOwner() {
        require(msg.sender == owner, "Solo owner");
        _;
    }
    modifier onlyOracle() {
        require(msg.sender == oracle, "Solo oraculo");
        _;
    }
    modifier sessionActive() {
        require(Issessionactive, "No hay sesion activa");
        _;
    }
    modifier onlyCurrentUser() {
        require(msg.sender == currentuser, "No eres el usuario actual");
        _;
    }
    modifier noActiveSession() {
        require(!Issessionactive, "Ya hay una sesion activa");
        _;
    }
    modifier whenNotPaused() {
        require(!paused, "Contrato en pausa");
        _;
    }
    modifier nonReentrant() {
        require(!_entered, "Reentrada");
        _entered = true;
        _;
        _entered = false;
    }

    constructor(address _oracle, address _serviceProvider) {
        require(_oracle != address(0), "Oracle invalido");
        require(_serviceProvider != address(0), "Proveedor invalido");
        owner = msg.sender;
        oracle = _oracle;
        serviceProvider = _serviceProvider;
    }

    // --- Control operacional ---
    function pause() external onlyOwner {
        require(!paused, "Ya esta en pausa");
        paused = true;
        emit Paused(msg.sender);
    }
    function unpause() external onlyOwner {
        require(paused, "No esta en pausa");
        paused = false;
        emit Unpaused(msg.sender);
    }

    // --- Sesion ---
    function StartSession(uint256 _unitPrice)
        external
        payable
        noActiveSession
        whenNotPaused
        nonReentrant
    {
        require(_unitPrice > 0, "Precio unitario debe ser > 0");
        require(msg.value >= minDeposit, "Deposito < minimo");
        require(msg.value >= _unitPrice, "Deposito insuficiente para 1 unidad");

        currentuser = msg.sender;
        deposit = msg.value;
        unitprice = _unitPrice;
        unitsconsumed = 0;
        totalcost = 0;
        Issessionactive = true;
        sessionStartTime = block.timestamp;

        totalsessions += 1;

        emit SessionStarted(msg.sender, msg.value, _unitPrice, block.timestamp, "Sesion iniciada correctamente");
    }

    /// Permite agregar mas ETH al deposito durante la sesion
    function addDeposit() external payable sessionActive onlyCurrentUser whenNotPaused nonReentrant {
        require(msg.value > 0, "Monto = 0");
        deposit += msg.value;
        emit DepositToppedUp(msg.sender, msg.value, deposit);
    }

    function ReportUsage(uint256 units)
        external
        onlyOracle
        sessionActive
        whenNotPaused
    {
        require(units > 0, "Unidades debe ser > 0");

        uint256 cost = units * unitprice;
        require(totalcost + cost <= deposit, "Costo excede deposito");

        // CORRECCION: sumar unidades consumidas
        unitsconsumed += units;
        totalcost += cost;

        emit UsageReported(units, unitsconsumed, totalcost, block.timestamp, "Consumo reportado por el oraculo");
    }

    function CloseSession()
        external
        sessionActive
        onlyCurrentUser
        whenNotPaused
        nonReentrant
    {
        uint256 _totalCost = totalcost;
        uint256 refund = deposit - _totalCost;
        uint256 providerEarnings = _totalCost;
        address user = currentuser;

        _clearSession();

        if (providerEarnings > 0) {
            totalEarnings += providerEarnings;
            (bool ps, ) = serviceProvider.call{value: providerEarnings}("");
            require(ps, "Error transferencia proveedor");
        }
        if (refund > 0) {
            (bool us, ) = user.call{value: refund}("");
            require(us, "Error reembolso usuario");
        }

        emit SessionClosed(user, _totalCost, refund, providerEarnings, block.timestamp, "Sesion cerrada - Pago procesado");
    }

    function CancelSession()
        external
        sessionActive
        onlyCurrentUser
        whenNotPaused
        nonReentrant
    {
        require(unitsconsumed == 0, "No se puede cancelar con consumo");

        uint256 refundAmount = deposit;
        address user = currentuser;

        _clearSession();

        (bool success, ) = user.call{value: refundAmount}("");
        require(success, "Error en reembolso total");

        emit SessionCancelled(user, refundAmount, block.timestamp, "Sesion cancelada - Reembolso total");
    }

    function emergencyCloseSession()
        external
        onlyOracle
        sessionActive
        nonReentrant
    {
        uint256 _totalCost = totalcost;
        uint256 refund = deposit - _totalCost;
        address user = currentuser;

        _clearSession();

        if (_totalCost > 0) {
            totalEarnings += _totalCost;
            (bool ps, ) = serviceProvider.call{value: _totalCost}("");
            require(ps, "Error transferencia proveedor");
        }
        if (refund > 0) {
            (bool us, ) = user.call{value: refund}("");
            require(us, "Error reembolso usuario");
        }

        emit SessionClosed(user, _totalCost, refund, _totalCost, block.timestamp, "Sesion cerrada por emergencia");
    }

    // --- Getters & helpers ---
    function _clearSession() internal {
        currentuser = address(0);
        deposit = 0;
        unitprice = 0;
        unitsconsumed = 0;
        totalcost = 0;
        Issessionactive = false;
        sessionStartTime = 0;
    }

    function getSessionInfo()
        external
        view
        returns (
            address user,
            uint256 _deposit,
            uint256 _unitPrice,
            uint256 _unitsConsumed,
            uint256 _totalCost,
            uint256 _availableRefund,
            bool _isActive,
            uint256 _startTime
        )
    {
        uint256 availableRefund = Issessionactive ? (deposit - totalcost) : 0;
        return (currentuser, deposit, unitprice, unitsconsumed, totalcost, availableRefund, Issessionactive, sessionStartTime);
    }

    function hasActiveSession() external view returns (bool) {
        return Issessionactive;
    }

    function calculateCost(uint256 units) external view returns (uint256) {
        require(Issessionactive, "No hay sesion activa");
        return unitprice * units;
    }

    function getStats()
        external
        view
        returns (uint256 _totalSessions, uint256 _totalEarnings, uint256 _contractBalance)
    {
        return (totalsessions, totalEarnings, address(this).balance);
    }

    function canConsumeUnits(uint256 units) external view returns (bool) {
        if (!Issessionactive) return false;
        uint256 cost = units * unitprice;
        return (totalcost + cost <= deposit);
    }

    // --- Admin ---
    function updateOracle(address newOracle) external onlyOwner {
        require(newOracle != address(0), "Direccion invalida");
        emit OracleUpdated(oracle, newOracle);
        oracle = newOracle;
    }

    function updateServiceProvider(address newProvider) external onlyOwner {
        require(newProvider != address(0), "Direccion invalida");
        emit ServiceProviderUpdated(serviceProvider, newProvider);
        serviceProvider = newProvider;
    }

    function updateMinDeposit(uint256 newMinDeposit) external onlyOwner {
        emit MinDepositUpdated(minDeposit, newMinDeposit);
        minDeposit = newMinDeposit;
    }

    function emergencyWithdraw(address to, uint256 amount) external onlyOwner nonReentrant {
        require(!Issessionactive, "Hay sesion activa");
        require(to != address(0), "Destino invalido");
        require(amount <= address(this).balance, "Excede balance");
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "Retiro fallido");
    }

    // --- ETH ingress ---
    receive() external payable {
        revert("Usa StartSession/addDeposit");
    }

    fallback() external payable {
        revert("Funcion no encontrada");
    }
}
