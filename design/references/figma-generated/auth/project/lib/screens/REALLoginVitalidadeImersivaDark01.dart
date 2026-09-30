import 'package:flutter/material.dart';
class REALLoginVitalidadeImersivaDark01 extends StatefulWidget {
	const REALLoginVitalidadeImersivaDark01({super.key});
	@override
	REALLoginVitalidadeImersivaDark01State createState() => REALLoginVitalidadeImersivaDark01State();
}
class REALLoginVitalidadeImersivaDark01State extends State<REALLoginVitalidadeImersivaDark01> {
	@override
	Widget build(BuildContext context) {
		return Scaffold(
			body: SafeArea(
				child: Container(
					constraints: const BoxConstraints.expand(),
					color: Color(0xFFFFFFFF),
					child: Column(
						crossAxisAlignment: CrossAxisAlignment.start,
						children: [
							Expanded(
								child: IntrinsicHeight(
									child: Container(
										color: Color(0xFF050E1E),
										width: double.infinity,
										height: double.infinity,
										child: SingleChildScrollView(
											padding: const EdgeInsets.only( bottom: 24, left: 24, right: 24),
											child: Column(
												crossAxisAlignment: CrossAxisAlignment.start,
												children: [
													IntrinsicHeight(
														child: Container(
															margin: const EdgeInsets.only( top: 40, bottom: 8),
															width: double.infinity,
															child: Column(
																crossAxisAlignment: CrossAxisAlignment.start,
																children: [
																	Text(
																		"MoveMind",
																		style: TextStyle(
																			color: Color(0xFF81B6FF),
																			fontSize: 28,
																			fontWeight: FontWeight.bold,
																		),
																	),
																]
															),
														),
													),
													IntrinsicHeight(
														child: Container(
															padding: const EdgeInsets.only( top: 184),
															width: double.infinity,
															child: Column(
																crossAxisAlignment: CrossAxisAlignment.start,
																children: [
																	IntrinsicHeight(
																		child: Container(
																			width: double.infinity,
																			child: Column(
																				crossAxisAlignment: CrossAxisAlignment.start,
																				children: [
																					IntrinsicHeight(
																						child: Container(
																							margin: const EdgeInsets.only( bottom: 8),
																							width: double.infinity,
																							child: Column(
																								children: [
																									Text(
																										"Bem-vindo de volta",
																										style: TextStyle(
																											color: Color(0xFFDAE6FF),
																											fontSize: 24,
																											fontWeight: FontWeight.bold,
																										),
																									),
																								]
																							),
																						),
																					),
																					IntrinsicHeight(
																						child: Container(
																							width: double.infinity,
																							child: Column(
																								children: [
																									Text(
																										"Entre para continuar seu ritmo.",
																										style: TextStyle(
																											color: Color(0xFF98ACD1),
																											fontSize: 16,
																										),
																									),
																								]
																							),
																						),
																					),
																				]
																			),
																		),
																	),
																	IntrinsicHeight(
																		child: Container(
																			decoration: BoxDecoration(
																				borderRadius: BorderRadius.circular(12),
																				color: Color(0x00FFFFFF),
																				boxShadow: [
																					BoxShadow(
																						color: Color(0x1A000000),
																						blurRadius: 6,
																						offset: Offset(0, 4),
																					),
																				],
																			),
																			padding: const EdgeInsets.all(25),
																			margin: const EdgeInsets.only( top: 32),
																			width: double.infinity,
																			child: Column(
																				crossAxisAlignment: CrossAxisAlignment.start,
																				children: [
																					IntrinsicHeight(
																						child: Container(
																							margin: const EdgeInsets.only( bottom: 24),
																							width: double.infinity,
																							child: Column(
																								crossAxisAlignment: CrossAxisAlignment.start,
																								children: [
																									IntrinsicHeight(
																										child: Container(
																											margin: const EdgeInsets.only( bottom: 4, left: 4, right: 4),
																											width: double.infinity,
																											child: Column(
																												crossAxisAlignment: CrossAxisAlignment.start,
																												children: [
																													Text(
																														"E-mail",
																														style: TextStyle(
																															color: Color(0xFF98ACD1),
																															fontSize: 12,
																														),
																													),
																												]
																											),
																										),
																									),
																									IntrinsicHeight(
																										child: Container(
																											decoration: BoxDecoration(
																												border: Border.all(
																													color: Color(0xFF354868),
																													width: 1,
																												),
																												borderRadius: BorderRadius.circular(8),
																												color: Color(0xFF102644),
																											),
																											padding: const EdgeInsets.only( top: 11, bottom: 11, left: 16, right: 16),
																											width: double.infinity,
																											child: Row(
																												children: [
																													Container(
																														margin: const EdgeInsets.only( right: 13),
																														width: 20,
																														height: 24,
																														child: Image.network(
																															"https://storage.googleapis.com/tagjs-prod.appspot.com/v1/XIqD9UonqM/aqki4hdo_expires_30_days.png",
																															fit: BoxFit.fill,
																														)
																													),
																													Expanded(
																														child: IntrinsicHeight(
																															child: Container(
																																width: double.infinity,
																																child: Column(
																																	crossAxisAlignment: CrossAxisAlignment.start,
																																	children: [
																																		Text(
																																			"lucas@email.com",
																																			style: TextStyle(
																																				color: Color(0xFFDAE6FF),
																																				fontSize: 14,
																																			),
																																		),
																																	]
																																),
																															),
																														),
																													),
																												]
																											),
																										),
																									),
																								]
																							),
																						),
																					),
																					IntrinsicHeight(
																						child: Container(
																							margin: const EdgeInsets.only( bottom: 24),
																							width: double.infinity,
																							child: Column(
																								crossAxisAlignment: CrossAxisAlignment.start,
																								children: [
																									IntrinsicHeight(
																										child: Container(
																											margin: const EdgeInsets.only( bottom: 4, left: 4, right: 4),
																											width: double.infinity,
																											child: Column(
																												crossAxisAlignment: CrossAxisAlignment.start,
																												children: [
																													Text(
																														"Senha",
																														style: TextStyle(
																															color: Color(0xFF98ACD1),
																															fontSize: 12,
																														),
																													),
																												]
																											),
																										),
																									),
																									IntrinsicHeight(
																										child: Container(
																											decoration: BoxDecoration(
																												border: Border.all(
																													color: Color(0xFF354868),
																													width: 1,
																												),
																												borderRadius: BorderRadius.circular(8),
																												color: Color(0xFF102644),
																											),
																											padding: const EdgeInsets.only( top: 11, bottom: 11, left: 16, right: 16),
																											margin: const EdgeInsets.only( bottom: 4),
																											width: double.infinity,
																											child: Row(
																												children: [
																													Container(
																														margin: const EdgeInsets.only( right: 17),
																														width: 16,
																														height: 24,
																														child: Image.network(
																															"https://storage.googleapis.com/tagjs-prod.appspot.com/v1/XIqD9UonqM/xam5exry_expires_30_days.png",
																															fit: BoxFit.fill,
																														)
																													),
																													Expanded(
																														child: IntrinsicHeight(
																															child: Container(
																																margin: const EdgeInsets.only( right: 11),
																																width: double.infinity,
																																child: Column(
																																	crossAxisAlignment: CrossAxisAlignment.start,
																																	children: [
																																		Text(
																																			"••••••••",
																																			style: TextStyle(
																																				color: Color(0xFFDAE6FF),
																																				fontSize: 14,
																																			),
																																		),
																																	]
																																),
																															),
																														),
																													),
																													Container(
																														width: 22,
																														height: 23,
																														child: Image.network(
																															"https://storage.googleapis.com/tagjs-prod.appspot.com/v1/XIqD9UonqM/4qm82jdy_expires_30_days.png",
																															fit: BoxFit.fill,
																														)
																													),
																												]
																											),
																										),
																									),
																									IntrinsicHeight(
																										child: Container(
																											padding: const EdgeInsets.only( right: 1),
																											width: double.infinity,
																											child: Column(
																												crossAxisAlignment: CrossAxisAlignment.end,
																												children: [
																													Text(
																														"Esqueceu a senha?",
																														style: TextStyle(
																															color: Color(0xFF81B6FF),
																															fontSize: 12,
																														),
																													),
																												]
																											),
																										),
																									),
																								]
																							),
																						),
																					),
																					InkWell(
																						onTap: () { print('Pressed'); },
																						child: IntrinsicHeight(
																							child: Container(
																								decoration: BoxDecoration(
																									borderRadius: BorderRadius.circular(9999),
																									color: Color(0xFF81B6FF),
																								),
																								padding: const EdgeInsets.symmetric(vertical: 16),
																								margin: const EdgeInsets.only( bottom: 24),
																								width: double.infinity,
																								child: Column(
																									children: [
																										Text(
																											"Entrar",
																											style: TextStyle(
																												color: Color(0xFF003362),
																												fontSize: 12,
																											),
																										),
																									]
																								),
																							),
																						),
																					),
																					IntrinsicHeight(
																						child: Container(
																							padding: const EdgeInsets.symmetric(vertical: 8),
																							margin: const EdgeInsets.only( bottom: 24),
																							width: double.infinity,
																							child: Row(
																								children: [
																									Expanded(
																										child: Container(
																											height: 1,
																											width: double.infinity,
																											child: SizedBox(),
																										),
																									),
																									IntrinsicWidth(
																										child: IntrinsicHeight(
																											child: Container(
																												padding: const EdgeInsets.only( left: 16, right: 16),
																												child: Column(
																													crossAxisAlignment: CrossAxisAlignment.start,
																													children: [
																														Text(
																															"ou",
																															style: TextStyle(
																																color: Color(0xFF98ACD1),
																																fontSize: 12,
																															),
																														),
																													]
																												),
																											),
																										),
																									),
																									Expanded(
																										child: Container(
																											height: 1,
																											width: double.infinity,
																											child: SizedBox(),
																										),
																									),
																								]
																							),
																						),
																					),
																					InkWell(
																						onTap: () { print('Pressed'); },
																						child: IntrinsicHeight(
																							child: Container(
																								decoration: BoxDecoration(
																									border: Border.all(
																										color: Color(0xFF354868),
																										width: 1,
																									),
																									borderRadius: BorderRadius.circular(9999),
																									color: Color(0xFF102644),
																								),
																								padding: const EdgeInsets.symmetric(vertical: 17),
																								width: double.infinity,
																								child: Row(
																									mainAxisAlignment: MainAxisAlignment.center,
																									children: [
																										Container(
																											decoration: BoxDecoration(
																												borderRadius: BorderRadius.circular(9999),
																											),
																											margin: const EdgeInsets.only( right: 8),
																											width: 20,
																											height: 20,
																											child: ClipRRect(
																												borderRadius: BorderRadius.circular(9999),
																												child: Image.network(
																													"https://storage.googleapis.com/tagjs-prod.appspot.com/v1/XIqD9UonqM/rlp0ml0u_expires_30_days.png",
																													fit: BoxFit.fill,
																												)
																											)
																										),
																										Text(
																											"Continuar com Google",
																											style: TextStyle(
																												color: Color(0xFFDAE6FF),
																												fontSize: 12,
																											),
																										),
																									]
																								),
																							),
																						),
																					),
																				]
																			),
																		),
																	),
																	IntrinsicHeight(
																		child: Container(
																			padding: const EdgeInsets.symmetric(vertical: 32),
																			width: double.infinity,
																			child: Column(
																				crossAxisAlignment: CrossAxisAlignment.start,
																				children: [
																					IntrinsicHeight(
																						child: Container(
																							margin: const EdgeInsets.only( bottom: 8),
																							width: double.infinity,
																							child: Column(
																								children: [
																									Text(
																										"Seus dados permanecem protegidos.",
																										style: TextStyle(
																											color: Color(0xFF98ACD1),
																											fontSize: 12,
																										),
																									),
																								]
																							),
																						),
																					),
																					IntrinsicHeight(
																						child: Container(
																							width: double.infinity,
																							child: Column(
																								children: [
																									Text(
																										"Não tem uma conta? Criar agora",
																										style: TextStyle(
																											color: Color(0xFF98ACD1),
																											fontSize: 12,
																										),
																									),
																								]
																							),
																						),
																					),
																				]
																			),
																		),
																	),
																]
															),
														),
													),
												],
											)
										),
									),
								),
							),
						],
					),
				),
			),
		);
	}
}