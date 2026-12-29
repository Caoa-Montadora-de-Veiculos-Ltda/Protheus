#include "TOTVS.CH"

/* ----------------------------------------------------------------------
User Function F040BLQ
Ponto de entrada utilizado para permitir ou nao o uso da rotina FINA040/
FINA740 (Incluir/Alterar/Excluir/Substituir) por um determinado usuario
em determinada situacao.

Regra DealerNet (CONFIRMADA com o Eder em 20/08/2026, via audio):
- Cancelamento (exclusao) de titulo DealerNet SO pode ocorrer via
  instrucao automatica vinda do proprio DealerNet (chamada via
  MsExecAuto). NAO TEM CONTINGENCIA MANUAL para esse cenario - se um
  usuario tentar excluir manualmente um titulo DealerNet pela tela,
  deve ser SEMPRE bloqueado, independente de vinculo bancario.
- Distincao entre chamada automatica (ExecAuto) e manual (tela) feita
  verificando a existencia da variavel lMsErroAuto, que o proprio motor
  do MsExecAuto sempre cria antes de rodar a rotina de destino.

Regra nova (MIT044/GAP019 - ID213, secao 3.08.02):
- Antes de permitir a exclusao/substituicao de um titulo, valida a
  situacao bancaria via controle Z20 (CAOA68):
    1) Sem vinculo bancario (ou pendente sem bordero) -> libera direto
    2) Vinculado a bordero mas sem remessa CNAB gerada -> remove o
       vinculo automaticamente (reaproveita C68CANCT/Transferencia
       FINA060) e libera a exclusao
    3) Ja possui remessa gerada/Nosso Numero/confirmacao do banco ->
       bloqueia a exclusao direta. Oferece ao usuario a opcao de
       contingencia manual para gerar a instrucao de Pedido de Baixa/
       Cancelamento na hora (mesmo mecanismo que a automacao usaria,
       reaproveitando a infraestrutura nativa FI2/SEB da FINA151),
       conforme diretriz da CAOA de que todo processo automatico deve
       ter uma opcao de acionamento manual de contingencia.

@type   Function
@author Wanderley M Silva
@since  20/08/2026
@see    MIT044/GAP019 (ID213) - 3.08.02 - Analise de Cancelamento de titulo/NF

Regra EIC09 (MIT041 - Claim, Garantia e Reembolso, GAP ID 219), 20/10/2026, Joni:
- Titulo gerado pelo Controle Fin Import (E1_ORIGEM = "F0121910") so pode ser
  alterado, excluido ou substituido pelo proprio SIGAEIC (motor do F0121911).
  Fora dele -> .F. com Help. Fica no comeco da funcao, antes do ramo DealerNet
  (que tem Return proprio). DealerNet e vinculo bancario Z20 continuam iguais.
@history 20/10/2026; Joni; EIC09 - trava dos titulos do Controle Fin Import (acrescimo; regras existentes sem alteracao).

Regra Gera CR (Chamado 000953), 09/11/2026, Wanderley M Silva:
- Titulo gerado pelo Gera CR (Funcoes Contas a Pagar > Outras Acoes, U_xGerCR no
  F050ROT.PRW) so pode ser excluido/estornado pela propria rotina, no SE2.
- Identificacao: E1_TIPO = FS_GERCRTP (SX6, opcional, default "NCC") e E1_TITPAI
  iniciado por "CP" (gravado pelo U_xGerCR como "CP" + chave do SE2).
- Bloqueia somente a exclusao/cancelamento feito manualmente pela tela do Contas
  a Receber (FunName FINA040/FINA740 e sem MsExecAuto). Exclusoes disparadas por
  outras rotinas (ex.: exclusao do titulo pai no SE2, via ExecAuto) nao sao barradas.
  Mesma distincao manual x ExecAuto (Type("lMsErroAuto")) usada na regra DealerNet.
- Validado antes do vinculo bancario Z20 para nao remover vinculo de bordero de
  um titulo cuja exclusao sera bloqueada.
@history 09/11/2026; Wanderley M Silva; Chamado 000953 - trava dos titulos do Gera CR (acrescimo; regras existentes sem alteracao).
@history 24/11/2026; Joni; Chamado 001000 - exclusao da MEMO (PVM) pelo cancelamento da NF (U_MS520DEL) tratada como automatica,
         igual ao DealerNet: sem a permissao FS_EXCDEAL e sem a contingencia manual do vinculo bancario (acrescimo).
@history 26/11/2026; Joni; Chamado 001013 (GAP 213, cenario 250) - titulo ja retirado do bordero pelo
         cancelamento manual (E1_INSTR1 = "12", sem E1_NUMBOR): usuario do FS_EXCDEAL exclui sem a
         mensagem CAOA68; demais usuarios continuam bloqueados com a mensagem (acrescimo).
@history 30/11/2026; Joni; Chamado 001023 - exclusao do titulo pela parcela excluida no pedido de veiculo (U_VA060FIN,
         VEIA060CAOA_PE) tratada como automatica, como a do U_MS520DEL: sem a permissao FS_EXCDEAL (acrescimo).
@history 03/12/2026; Joni; Chamado 001038 (Devolucao Parcelada, cenario 181) - exclusao da MEMO (PVM) pela devolucao da
         venda (U_MT103FIM, fCancMemo) e pelo job da CAOA68 depois da remessa de cancelamento (C68DelDev) tratadas
         como automaticas, como a do U_MS520DEL: sem a permissao FS_EXCDEAL e sem a contingencia manual (acrescimo).
@history 09/12/2026; Joni; Chamado 001054 (MIT031 TSC, cenario 246) - titulo a receber gerado pela Transferencia de Saldos entre
         Carteiras so e excluido/substituido pelo cancelamento da TSC (U_F0192732) (acrescimo).
@history 22/12/2026; Wanderley M Silva; Chamado 001078 - cancelamento manual (12) aciona o envio imediato da CAOA68 (U_C68CANIM).
---------------------------------------------------------------------- */
User Function F040BLQ()
	Local lRet    := .T.
	Local cMsgRet := ""
	Local lJob    := Isblind()
	Local cIdTSC  := ""

	//Chamado 001054 (TSC) - titulo gerado pela Transferencia de Saldos entre Carteiras: exclusao/substituicao so pela TSC
	If !INCLUI .And. !ALTERA .And. !FwIsInCallStack("U_F0192732") .And. FindFunction("U_F0192734")
		cIdTSC := U_F0192734("R")
		If !Empty(cIdTSC)
			Help(,,"F040BLQ",,"Este título foi gerado pela Transferência de Saldos entre Carteiras (ID " + cIdTSC + ").",1,0,,,,,, ;
				{"Use Rastreabilidade / Cancelar baixa da TSC para estornar a transferência."})
			Return .F.
		EndIf
	EndIf

	//Exclusao manual de Titulo gerado pelo Dealernet
	//Chamado 001000 - a exclusao da MEMO (PVM) pelo cancelamento da NF (MS520DEL/fCancPVM) e automatica,
	//como a do DealerNet pelo job: nao passa pela permissao de usuario (FS_EXCDEAL)
	//Chamado 001023 - idem para a parcela excluida no pedido de veiculo (U_VA060FIN, VEIA060CAOA_PE)
	//Chamado 001038 - idem para a devolucao da venda (U_MT103FIM) e para o job da CAOA68 executado pelo menu (C68DELDEV)
	If IsInCallStack("FA040DELET") .And. !lJob .And. !FwIsInCallStack("U_MS520DEL") .And. !FwIsInCallStack("U_VA060FIN") ;
		.And. !FwIsInCallStack("U_MT103FIM") .And. !FwIsInCallStack("C68DELDEV")
		If !FValidPVM()
			Return .F.
		Endif
	EndIf

	// --- EIC09 (MIT041/ID219) - titulo do Controle Fin Import so pelo SIGAEIC ---
	If !INCLUI .And. FindFunction("U_F0121911")
		If !U_F0121911("TRAVA", "alterado, excluído nem substituído", "F040BLQ")
			Return .F.
		EndIf
	EndIf

	If !INCLUI .And. !ALTERA   // fluxo de Exclusao/Substituicao

		// --- MIT044/ID213 (20/08/2026) - regra DealerNet confirmada com o Eder ---
		If SE1->E1_ORIGEM == "DEALERNT"

			If Type("lMsErroAuto") <> "U"

				// Chamada automatica (ExecAuto) - presume-se instrucao vinda do
				// proprio DealerNet. Libera o cancelamento sem nenhuma validacao
				// adicional de vinculo bancario, conforme orientacao do Eder.
				lRet := .T.

			Else

				// Chamada manual (usuario na tela) - SEMPRE bloqueia, sem
				// contingencia. Cancelamento de titulo DealerNet so pode vir
				// automaticamente do proprio DealerNet.
				lRet    := .F.
				cMsgRet :=  "Título gerado via integração Dealernet" + CRLF + ;
							"Não pode ser excluído manualmente! O cancelamento deve ser" + CRLF + ;
							"originado por instrução automática do próprio DealerNet."

				Help(	NIL											,;
							NIL											,;
							"F040BLQ"    		                        ,;
							NIL											,;
							cMsgRet						                ,;
							1											,;
							0											,;
							NIL											,;
							NIL											,;
							NIL											,;
							NIL											,;
							NIL											,;
							{"Cancelamentos devem ser originados pelo DealerNet"}      ;
						)

			EndIf

			Return lRet

		EndIf

		// --- Chamado 000953 - titulo do Gera CR so pode ser excluido/estornado pela propria rotina (SE2) ---
		If AllTrim(FunName()) $ "FINA040|FINA740" .And. Type("lMsErroAuto") == "U" .And. fTitGerCR()

			lRet    := .F.
			cMsgRet :=  "Título gerado pela funcionalidade Gera CR do Contas a Pagar." + CRLF + ;
						"Não pode ser excluído pelo Contas a Receber!"

			Help(	NIL											,;
						NIL											,;
						"F040BLQ"    		                        ,;
						NIL											,;
						cMsgRet						                ,;
						1											,;
						0											,;
						NIL											,;
						NIL											,;
						NIL											,;
						NIL											,;
						NIL											,;
						{"Realize a exclusão/estorno pela rotina Gera CR, em Funções Contas a Pagar > Outras Ações > Gera CR."} ;
					)

			Return (lRet)

		EndIf

		// --- MIT044/GAP019 (ID213) - 3.08.02: validacao de vinculo bancario ---
		lRet := fValidaExcCAOA()

		If lRet .and. FindFunction("U_F0121804")
			lRet := U_F0121804()	//Valida se o Título foi gerado pelo módulo SIGAEIC [EIC06-ID01218-Repatriamento]
		Endif

	Elseif	ALTERA .and. FindFunction("U_F0121804")
		lRet := U_F0121804()		//Valida se o Título foi gerado pelo módulo SIGAEIC [EIC06-ID01218-Repatriamento]
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fValidaExcCAOA
Consulta o controle bancario da CAOA68 (Z20) para o titulo posicionado
na SE1 e decide se a exclusao pode prosseguir, precisa de remocao
controlada de vinculo, ou deve ser bloqueada ate confirmacao do banco.
@type   Static Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
Static Function fValidaExcCAOA()
	Local lRet       := .T.
	Local lTemZ20     := .F.
	Local cStatus     := ""
	Local cBorAtual   := ""
	Local lAbriuZ20   := .F.

	// MIT044/ID213 - mesma precaucao ja aplicada em outros pontos (P36/SE1/Z20):
	// a Z20 pode nao estar aberta na sessao corrente do FINA040/FINA740.
	If Select("Z20") == 0
		// ChkFile abre a tabela e já carrega todos os índices do dicionário (SIX)
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf



	// MIT044/ID213 - correcao (20/08/2026): indice 1 da Z20 e apenas
	// Z20_FILIAL+Z20_TITULO (confirmado). Como um titulo pode ter mais de
	// uma parcela (varios registros de Z20 com o mesmo titulo), busca pelo
	// prefixo Filial+Titulo e percorre os registros ate achar a combinacao
	// exata de Parcela+Prefixo+Tipo.
	Z20->(DbSetOrder(1)) // Z20_FILIAL+Z20_TITULO

	If Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
		While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
			If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO
				lTemZ20   := .T.
				cStatus   := AllTrim(Z20->Z20_STATUS)
				cBorAtual := AllTrim(Z20->Z20_BORD)
				Exit
			EndIf
			Z20->(DbSkip())
		EndDo
	EndIf

	If !lTemZ20 .Or. cStatus == "1"

		// Sem vinculo bancario (ou pendente sem bordero) -> libera direto
		lRet := .T.

	ElseIf cStatus == "2"

		// Vinculado a bordero, mas CNAB ainda nao gerado -> remove o vinculo
		// automaticamente (mesma logica do Cancelar Bordero da CAOA68) e libera
		lRet := U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)

		If lRet
			MsgInfo("Vínculo com o borderô " + cBorAtual + " removido automaticamente para permitir a exclusão.", "CAOA68")
		Else
			MsgAlert("Não foi possível remover o vínculo com o borderô " + cBorAtual + ". Exclusão não realizada.", "CAOA68")
		EndIf

	Else

		// cStatus >= "3" (CNAB Gerado, Registrado Banco, Ocorrencia, Aguardando etc.)

		If FwIsInCallStack("U_xPrcZ07") .Or. FwIsInCallStack("C68DELDEV") .Or. IsBlind() .Or. FwIsInCallStack("U_MS520DEL") .Or. FwIsInCallStack("U_VA060FIN") ;
			.Or. FwIsInCallStack("U_MT103FIM")	//Chamado 001038 - MEMO (PVM) da venda devolvida, fora do bordero

			// Chamado 000926 - exclusao automatica (DealerNet / job CAOA68):
			// a instrucao 02 ja foi tratada pelo proprio fluxo do job.
			// Chamado 001000 - exclusao da MEMO (PVM) pelo cancelamento da NF: o MS520DEL so exclui
			// por aqui o titulo ja fora do bordero; em bordero com remessa ele marca 02 + Z20 7 para o job.
			// Chamado 001023 - mesma regra para a parcela excluida no pedido de veiculo (U_VA060FIN).
			lRet := .T.

		ElseIf AllTrim(SE1->E1_INSTR1) $ "02|12" .And. cStatus == "7"

			// Chamado 000926 - cancelamento ja solicitado, aguardando o job
			MsgInfo("O cancelamento deste título já foi solicitado e está aguardando o envio da remessa ao banco.", "CAOA68")
			lRet := .F.
		ElseIf AllTrim(SE1->E1_INSTR1) == "12" .And. Empty(SE1->E1_NUMBOR) .And. IsInCallStack("FA040DELET") .And. fUsrExcDl()

			// Chamado 001013 (GAP 213, cenario 250) - pedido de baixa ja enviado e titulo
			// fora do bordero: usuario autorizado no FS_EXCDEAL exclui sem a mensagem
			lRet := .T.
		ElseIf AllTrim(SE1->E1_INSTR1) == "12" .And. Empty(SE1->E1_NUMBOR)

			// Chamado 000926 - cancelamento manual ja enviado: titulo fora do bordero,
			// em aberto para baixa manual (item 5 do Eder) - nao gera nova instrucao
			MsgInfo("O pedido de cancelamento deste título já foi enviado ao banco e o título foi retirado do borderô." + CRLF + ;
				"Ele permanece em aberto no Contas a Receber para baixa manual.", "CAOA68")
			lRet := .F.

		Else

			If MsgYesNo("Este título já possui remessa CNAB gerada/confirmada pelo banco (borderô " + cBorAtual + ")." + CRLF + ;
				"Não é possível excluir diretamente." + CRLF + CRLF + ;
				"[Contingência] Deseja solicitar o cancelamento (Pedido de Baixa) ao banco?", "CAOA68 - Exclusão Bloqueada")

				If U_C68GERIN(cBorAtual, "F040BLQ")

					// Chamado 000926 - cancelamento MANUAL: '12' + Z20 em 7 para o job
					// gerar a remessa 02, retirar do bordero e manter o titulo em aberto.
					// (o C68GERIN grava '02' = Dealer, que o job EXCLUI, e status 5, que o job ignora)
					RecLock("SE1", .F.)
						SE1->E1_INSTR1 := "12"
					SE1->(MsUnlock())
					U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "12", "7")

					//Chamado 001078 - envia o cancelamento em segundo plano, sem esperar o Schedule da CAOA68
					If FindFunction("U_C68CANIM")
						U_C68CANIM(SE1->(Recno()))
					EndIf

					MsgInfo("Cancelamento solicitado." + CRLF + ;
						"O job enviará a remessa de Pedido de Baixa ao banco e retirará o título do borderô." + CRLF + ;
						"O título permanecerá em aberto no Contas a Receber para baixa manual.", "CAOA68")
				Else
					MsgAlert("Não foi possível gerar a instrução bancária. Consulte o Z20_LOG do título.", "CAOA68")
				EndIf

			Else
				MsgInfo("Exclusão cancelada. O título continua vinculado ao fluxo bancário.", "CAOA68")
			EndIf

			lRet := .F.   // nunca exclui direto - o titulo fica em aberto apos o cancelamento

		EndIf

	EndIf

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fTitGerCR
Chamado 000953 - Indica se o titulo SE1 posicionado foi gerado pelo Gera CR
(U_xGerCR no F050ROT.PRW): E1_TIPO = FS_GERCRTP (default "NCC") e E1_TITPAI
iniciado por "CP".
@type   Static Function
@author Wanderley M Silva
@since  09/11/2026
---------------------------------------------------------------------- */
Static Function fTitGerCR()

	Local cTipoGCR := AllTrim(SuperGetMV("FS_GERCRTP", .F., "NCC"))

Return ( AllTrim(SE1->E1_TIPO) == cTipoGCR .And. Left(SE1->E1_TITPAI, 2) == "CP" )

/* ----------------------------------------------------------------------
Static Function fUsrExcDl
Chamado 001013 - Indica se o usuario logado esta no parametro FS_EXCDEAL
(mesma leitura e mesma regra do FValidPVM: codigo do usuario contido no
conteudo do parametro; parametro vazio = ninguem).
@type   Static Function
@author Joni
@since  26/11/2026
---------------------------------------------------------------------- */
Static Function fUsrExcDl()

	Local cUserExc := AllTrim(SuperGetMV("FS_EXCDEAL", .F., "000000"))

Return ( !Empty(cUserExc) .And. AllTrim(RetCodUsr()) $ cUserExc )

/* ----------------------------------------------------------------------
Static Function FValidPVM

	Valida prefixo se o usuario logado pode excluir um titulo gerado pelo dealer 
	ou prefixo PVM

@type   Static Function
@author Gilvan Reis
@since  18/11/2026
---------------------------------------------------------------------- */
Static Function FValidPVM()

	Local cUserID  := RetCodUsr()
	Local cUserExc := SuperGetMV("FS_EXCDEAL",.F.,"000000")
	Local lret     := .T.

	If !Empty(SE1->E1_XIDP45) .OR. AllTrim(SE1->E1_PREFIXO) == "PVM"

		If AllTrim(cUserID) $ AllTrim(cUserExc)

			if AllTrim(SE1->E1_PREFIXO) == "PVM"
                   
                RecLock('SE1', .F.)
                    SE1->E1_ORIGEM := "FINA040"
                SE1->(MsUnlock())
                   
                lRet := .T.
			Else
				lRet := .T.	
			Endif
		else
			FWAlertError("Usuario sem permissão para excluir um titulo PVM ou gerado pelo Dealernet. PROCESSO ABORTADO", "ATENÇÃO")
			lRet := .F.
		Endif

	Endif

Return lRet
