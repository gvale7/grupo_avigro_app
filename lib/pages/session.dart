import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../models/pedido.dart';

String? get usuarioLogado =>
    AuthService.localEmail ?? FirebaseAuth.instance.currentUser?.email;

final Map<String, List<Pedido>> pedidosPorUsuario = {};

const String whatsappPhoneNumber = '5598992513797';
const String whatsappMessage =
    'Olá Grupo Avigro. Preciso de ajuda com meu pedido.';
final Uri whatsappUri = Uri(
  scheme: 'https',
  host: 'wa.me',
  path: whatsappPhoneNumber,
  queryParameters: {'text': whatsappMessage},
);
