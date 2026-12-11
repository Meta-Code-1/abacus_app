import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/chess_engine.dart';

class ChessScreen extends StatefulWidget {
  const ChessScreen({super.key});

  @override
  State<ChessScreen> createState() => _ChessScreenState();
}

class _ChessScreenState extends State<ChessScreen> {
  Widget _buildAvatarWidget(String? profileImage, {double size = 36, double iconSize = 20}) {
    if (profileImage != null && profileImage.isNotEmpty) {
      try {
        if (profileImage.startsWith('http://') || profileImage.startsWith('https://')) {
          return Image.network(
            profileImage,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _fallbackAvatarIcon(iconSize),
          );
        }
        final cleanBase64 = profileImage.contains(',') ? profileImage.split(',')[1] : profileImage;
        final bytes = base64Decode(cleanBase64);
        return Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallbackAvatarIcon(iconSize),
        );
      } catch (_) {}
    }
    return _fallbackAvatarIcon(iconSize);
  }

  Widget _fallbackAvatarIcon(double iconSize) {
    return Image.asset(
      'assets/images/48.png',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.person_rounded,
        color: Colors.white,
        size: iconSize,
      ),
    );
  }
  final ChessEngine _engine = ChessEngine();

  PieceColor _playerColor = PieceColor.white;
  AIDifficulty _difficulty = AIDifficulty.medium;

  Position? _selectedPosition;
  List<Move> _validMovesForSelected = [];
  Position? _lastMoveFrom;
  Position? _lastMoveTo;

  bool _isAIThinking = false;
  String _statusMessage = 'Your turn! Tap a piece to move.';

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  void _startNewGame() {
    setState(() {
      _engine.resetBoard();
      _selectedPosition = null;
      _validMovesForSelected = [];
      _lastMoveFrom = null;
      _lastMoveTo = null;
      _isAIThinking = false;
      _updateStatusMessage();
    });

    // If player selected Black, AI moves first as White
    if (_playerColor == PieceColor.black) {
      _triggerAIMove();
    }
  }

  void _updateStatusMessage() {
    if (_engine.isCheckmate(PieceColor.white)) {
      _statusMessage = _playerColor == PieceColor.white
          ? 'Checkmate! AI won the game.'
          : 'Checkmate! You won!';
      _showGameOverDialog(isWin: _playerColor == PieceColor.black, isDraw: false);
    } else if (_engine.isCheckmate(PieceColor.black)) {
      _statusMessage = _playerColor == PieceColor.black
          ? 'Checkmate! AI won the game.'
          : 'Checkmate! You won!';
      _showGameOverDialog(isWin: _playerColor == PieceColor.white, isDraw: false);
    } else if (_engine.isStalemate(_engine.currentTurn)) {
      _statusMessage = 'Stalemate! The game ends in a draw.';
      _showGameOverDialog(isWin: false, isDraw: true);
    } else if (_engine.isInCheck(_engine.currentTurn)) {
      final isPlayerTurn = _engine.currentTurn == _playerColor;
      _statusMessage = isPlayerTurn
          ? '⚠️ You are in Check! Protect your King!'
          : '⚡ AI is in Check!';
    } else {
      final isPlayerTurn = _engine.currentTurn == _playerColor;
      _statusMessage = isPlayerTurn ? 'Your turn to move.' : 'AI is thinking...';
    }
  }

  void _onSquareTapped(int row, int col) async {
    if (_isAIThinking || _engine.currentTurn != _playerColor) return;
    if (_engine.isCheckmate(PieceColor.white) ||
        _engine.isCheckmate(PieceColor.black) ||
        _engine.isStalemate(_engine.currentTurn)) {
      return;
    }

    final tappedPos = Position(row, col);
    final tappedPiece = _engine.pieceAt(row, col);

    // 1. If tapping on selected square -> deselect
    if (_selectedPosition == tappedPos) {
      setState(() {
        _selectedPosition = null;
        _validMovesForSelected = [];
      });
      return;
    }

    // 2. If a valid destination is tapped
    final matchingMoves = _validMovesForSelected.where((m) => m.to == tappedPos).toList();
    if (matchingMoves.isNotEmpty) {
      Move chosenMove = matchingMoves.first;

      // Handle Promotion selection if multiple promotion options exist
      if (matchingMoves.length > 1 && matchingMoves.first.promotion != null) {
        final PieceType? selectedPromo = await _showPromotionDialog();
        if (selectedPromo == null) return; // User cancelled promotion
        chosenMove = matchingMoves.firstWhere(
          (m) => m.promotion == selectedPromo,
          orElse: () => matchingMoves.first,
        );
      }

      _executePlayerMove(chosenMove);
      return;
    }

    // 3. If tapping own piece -> select it
    if (tappedPiece != null && tappedPiece.color == _playerColor) {
      final allLegal = _engine.getLegalMoves(_playerColor);
      final pieceMoves = allLegal.where((m) => m.from == tappedPos).toList();

      setState(() {
        _selectedPosition = tappedPos;
        _validMovesForSelected = pieceMoves;
      });
    } else {
      // Tapped empty square or enemy piece invalid for current piece
      setState(() {
        _selectedPosition = null;
        _validMovesForSelected = [];
      });
    }
  }

  void _executePlayerMove(Move move) {
    setState(() {
      _engine.makeMove(move);
      _lastMoveFrom = move.from;
      _lastMoveTo = move.to;
      _selectedPosition = null;
      _validMovesForSelected = [];
      _updateStatusMessage();
    });

    // Trigger AI move if game continues and it's AI's turn
    if (_engine.currentTurn != _playerColor &&
        !_engine.isCheckmate(PieceColor.white) &&
        !_engine.isCheckmate(PieceColor.black) &&
        !_engine.isStalemate(_engine.currentTurn)) {
      _triggerAIMove();
    }
  }

  void _triggerAIMove() async {
    setState(() {
      _isAIThinking = true;
      _statusMessage = '🤖 AI is thinking...';
    });

    // Artificial slight delay for realistic feel
    await Future.delayed(const Duration(milliseconds: 400));

    if (!mounted) return;

    final aiColor = _playerColor == PieceColor.white ? PieceColor.black : PieceColor.white;
    final aiMove = _engine.getAIMove(aiColor, _difficulty);

    if (aiMove != null) {
      setState(() {
        _engine.makeMove(aiMove);
        _lastMoveFrom = aiMove.from;
        _lastMoveTo = aiMove.to;
        _isAIThinking = false;
        _updateStatusMessage();
      });
    } else {
      setState(() {
        _isAIThinking = false;
        _updateStatusMessage();
      });
    }
  }

  void _undoMove() {
    if (_isAIThinking) return;
    setState(() {
      // Undo AI move and player move to return to player's turn
      if (_engine.moveHistory.isNotEmpty) {
        _engine.undoMove();
      }
      if (_engine.moveHistory.isNotEmpty && _engine.currentTurn != _playerColor) {
        _engine.undoMove();
      }

      if (_engine.moveHistory.isNotEmpty) {
        _lastMoveFrom = _engine.moveHistory.last.from;
        _lastMoveTo = _engine.moveHistory.last.to;
      } else {
        _lastMoveFrom = null;
        _lastMoveTo = null;
      }

      _selectedPosition = null;
      _validMovesForSelected = [];
      _updateStatusMessage();
    });
  }

  Future<PieceType?> _showPromotionDialog() async {
    return showDialog<PieceType>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final color = _playerColor;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Promote Pawn',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Select a piece to promote your pawn:'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  PieceType.queen,
                  PieceType.rook,
                  PieceType.bishop,
                  PieceType.knight,
                ].map((type) {
                  final dummyPiece = ChessPiece(type: type, color: color);
                  return GestureDetector(
                    onTap: () => Navigator.of(context).pop(type),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Image.asset(
                        dummyPiece.assetPath,
                        width: 44,
                        height: 44,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showGameOverDialog({required bool isWin, required bool isDraw}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final title = isDraw
            ? 'Stalemate!'
            : isWin
                ? '🏆 Victory!'
                : 'Defeat!';
        final message = isDraw
            ? 'The game ended in a draw!'
            : isWin
                ? 'Great job! You checkmated the AI!'
                : 'The AI checkmated your king. Don\'t give up!';

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 24,
              color: isWin ? Colors.green.shade700 : (isDraw ? Colors.orange.shade700 : Colors.red.shade700),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isWin
                    ? Icons.emoji_events_rounded
                    : (isDraw ? Icons.balance_rounded : Icons.sentiment_dissatisfied_rounded),
                size: 64,
                color: isWin ? Colors.amber : (isDraw ? Colors.orange : Colors.grey),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _startNewGame();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007AFF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Play Again', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    final aiColor = _playerColor == PieceColor.white ? PieceColor.black : PieceColor.white;
    final capturedByPlayer = _playerColor == PieceColor.white
        ? _engine.capturedBlackPieces
        : _engine.capturedWhitePieces;
    final capturedByAI = _playerColor == PieceColor.white
        ? _engine.capturedWhitePieces
        : _engine.capturedBlackPieces;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Dark slate theme for chess
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Chess vs AI',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'New Game',
            onPressed: _startNewGame,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Controls (Difficulty & Side Selector - Locked after game starts) ──
            Builder(
              builder: (context) {
                final isGameStarted = _engine.moveHistory.isNotEmpty;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Difficulty Selector Chips
                      Row(
                        children: AIDifficulty.values.map((diff) {
                          final isSelected = _difficulty == diff;
                          final label = diff.name[0].toUpperCase() + diff.name.substring(1);
                          return Padding(
                            padding: const EdgeInsets.only(right: 6.0),
                            child: ChoiceChip(
                              label: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : (isGameStarted ? Colors.grey.shade600 : Colors.grey.shade400),
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: const Color(0xFF007AFF),
                              disabledColor: isSelected
                                  ? const Color(0xFF007AFF).withValues(alpha: 0.5)
                                  : const Color(0xFF1E293B).withValues(alpha: 0.5),
                              backgroundColor: const Color(0xFF1E293B),
                              onSelected: isGameStarted
                                  ? null
                                  : (selected) {
                                      if (selected) {
                                        setState(() {
                                          _difficulty = diff;
                                        });
                                      }
                                    },
                            ),
                          );
                        }).toList(),
                      ),

                      // Side Switch (White / Black) - Disabled after game starts
                      Opacity(
                        opacity: isGameStarted ? 0.4 : 1.0,
                        child: InkWell(
                          onTap: isGameStarted
                              ? null
                              : () {
                                  setState(() {
                                    _playerColor = _playerColor == PieceColor.white
                                        ? PieceColor.black
                                        : PieceColor.white;
                                    _startNewGame();
                                  });
                                },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isGameStarted ? Icons.lock_outline_rounded : Icons.swap_horiz_rounded,
                                  color: isGameStarted ? Colors.grey.shade400 : Colors.amber.shade400,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _playerColor == PieceColor.white ? 'Play White' : 'Play Black',
                                  style: TextStyle(
                                    color: isGameStarted ? Colors.grey.shade400 : Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 8),

            // ── AI Player Card (Top) ──
            _buildPlayerCard(
              name: 'Bot Chess AI (${_difficulty.name.toUpperCase()})',
              isAI: true,
              isTurn: _engine.currentTurn == aiColor,
              isThinking: _isAIThinking,
              capturedPieces: capturedByAI,
              color: aiColor,
            ),

            const SizedBox(height: 12),

            // ── Interactive Chess Board ──
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF334155), width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _buildChessBoard(),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── User Player Card (Bottom) ──
            _buildPlayerCard(
              name: '${user?.fullName ?? 'You'} (${_playerColor == PieceColor.white ? 'White' : 'Black'})',
              isAI: false,
              isTurn: _engine.currentTurn == _playerColor,
              isThinking: false,
              capturedPieces: capturedByPlayer,
              color: _playerColor,
              userProfileImage: user?.profileImage,
            ),

            const SizedBox(height: 12),

            // ── Status Bar & Action Bar ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFF1E293B),
              child: Row(
                children: [
                  // Status Text
                  Expanded(
                    child: Row(
                      children: [
                        if (_isAIThinking) ...[
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF007AFF),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            _statusMessage,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Undo Button
                  TextButton.icon(
                    onPressed: _engine.moveHistory.isNotEmpty && !_isAIThinking ? _undoMove : null,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Undo'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.amber.shade400,
                      disabledForegroundColor: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerCard({
    required String name,
    required bool isAI,
    required bool isTurn,
    required bool isThinking,
    required List<ChessPiece> capturedPieces,
    required PieceColor color,
    String? userProfileImage,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isTurn ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTurn ? const Color(0xFF007AFF) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isAI ? const Color(0xFF334155) : const Color(0xFF007AFF),
              shape: BoxShape.circle,
              border: Border.all(
                color: isTurn ? const Color(0xFF007AFF) : Colors.white24,
                width: 1.5,
              ),
            ),
            child: ClipOval(
              child: isAI
                  ? Image.asset(
                      'assets/images/30.png',
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.smart_toy_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    )
                  : _buildAvatarWidget(userProfileImage),
            ),
          ),
          const SizedBox(width: 12),

          // Name and turn indicator
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    if (isTurn) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF007AFF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'TURN',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),

                // Captured pieces icons row
                SizedBox(
                  height: 20,
                  child: capturedPieces.isEmpty
                      ? Text(
                          'No captures yet',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
                        )
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: capturedPieces.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 2.0),
                              child: Image.asset(
                                capturedPieces[index].assetPath,
                                width: 16,
                                height: 16,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChessBoard() {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 64,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
      ),
      itemBuilder: (context, index) {
        // Board orientation: If player is Black, flip rows/cols so Black is at bottom
        int row = index ~/ 8;
        int col = index % 8;

        if (_playerColor == PieceColor.black) {
          row = 7 - row;
          col = 7 - col;
        }

        final pos = Position(row, col);
        final piece = _engine.pieceAt(row, col);

        final isLightSquare = (row + col) % 2 == 0;
        final squareColor = isLightSquare ? const Color(0xFFEEFEED) : const Color(0xFF769656);

        final isSelected = _selectedPosition == pos;
        final isValidMove = _validMovesForSelected.any((m) => m.to == pos);
        final isLastMove = _lastMoveFrom == pos || _lastMoveTo == pos;

        // Check if King is in check on this square
        final isKingInCheck = piece != null &&
            piece.type == PieceType.king &&
            piece.color == _engine.currentTurn &&
            _engine.isInCheck(_engine.currentTurn);

        return GestureDetector(
          onTap: () => _onSquareTapped(row, col),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFFF7EC6E)
                  : isLastMove
                      ? const Color(0xFFBACA44)
                      : squareColor,
            ),
            child: Stack(
              children: [
                // King Check Warning Glow
                if (isKingInCheck)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.6),
                      boxShadow: const [
                        BoxShadow(color: Colors.redAccent, blurRadius: 10, spreadRadius: 2),
                      ],
                    ),
                  ),

                // Piece Image
                if (piece != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Image.asset(
                        piece.assetPath,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.error_outline,
                          color: piece.color == PieceColor.white ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                  ),

                // Valid move indicator dot / ring
                if (isValidMove)
                  Center(
                    child: Container(
                      width: piece == null ? 14 : 36,
                      height: piece == null ? 14 : 36,
                      decoration: BoxDecoration(
                        color: piece == null
                            ? Colors.black.withValues(alpha: 0.25)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                        border: piece != null
                            ? Border.all(color: Colors.redAccent, width: 3.5)
                            : null,
                      ),
                    ),
                  ),

                // Board Rank/File Annotations
                if ((_playerColor == PieceColor.white ? col == 0 : col == 7))
                  Positioned(
                    top: 2,
                    left: 3,
                    child: Text(
                      '${8 - row}',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: isLightSquare ? const Color(0xFF769656) : const Color(0xFFEEFEED),
                      ),
                    ),
                  ),

                if ((_playerColor == PieceColor.white ? row == 7 : row == 0))
                  Positioned(
                    bottom: 2,
                    right: 3,
                    child: Text(
                      String.fromCharCode('a'.codeUnitAt(0) + col),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: isLightSquare ? const Color(0xFF769656) : const Color(0xFFEEFEED),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
