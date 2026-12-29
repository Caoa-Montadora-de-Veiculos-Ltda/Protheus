#include "totvs.ch"
#include "protheus.ch"
#include "fwbrowse.ch"

Static cMarcaMon := ""
Static oBrw := Nil
Static oTmp := Nil
Static lRefLin := .F.
Static aFiltAt := {}   // filtro da consulta atual (Atualizar Dados, 11/11/2026)
Static aTotMon := {{}, {}, {}, {}}   // totais por moeda: geral a pagar e a receber, selecionado a pagar e a receber (chamado 001050)
Static aSayTot := {}   // textos do rodape, na mesma ordem (chamado 001050)

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121606
Monitor EIC03. Lista as linhas ativas da P55 (P55_ATIVO = S), uma por
titulo, e grava bloqueio, desbloqueio ou chaveamento em linha nova
por U_F0121609.

@type function
@author Pedro Henrique
@since 08/10/2026
@version 1.17.0
@return nil
@history 04/11/2026, Pedro Henrique, Filtro inicial marca PO/PI, Embarque e Invoice
@history 04/11/2026, Pedro Henrique, Deschavear pede somente o motivo
@history 04/11/2026, Pedro Henrique, Coluna Chavear com o banco de P55_CHAVEA
@history 07/11/2026; Joni; Legenda Aberto/Baixado do Contas a Receber (BLQFIN A/X pelo E1_SALDO)
@history 07/11/2026; Joni; Coluna Dt Baixa (E1_BAIXA) do Contas a Receber
@history 07/11/2026; Joni; Legenda dinamica: ao mudar de linha rele a situacao no banco (F21606Ref)
@history 08/11/2026; Joni; Permissao por acao religada (FS_C012163/4/5; parametro vazio libera todos)
@history 08/11/2026; Joni; Coluna e filtro Invoice acham a invoice do titulo INV pela parcela do processo D
@history 08/11/2026; Joni; A acao preserva o texto da carta de credito (EIC08) no P55_OBSERV da linha nova
@history 08/11/2026; Joni; Dicas dos botoes (estavam "TESTE1".."TESTE4") e retirada de codigo comentado
@history 08/11/2026; Joni; Falha por titulo gravada no rastro (linha nao ativa, acao "<nome> - Falha", motivo | Falha: mensagem)
@history 08/11/2026; Joni; Des/Chavear em titulo chaveado pede o banco: vazio tira o chaveamento, preenchido troca o banco
@history 08/11/2026; Joni; Bloquear, Chavear e Trocar banco recusam titulo baixado (saldo zero)
@history 09/11/2026; Joni; Retorno CAOA: colunas Forn/Cliente, Loja, Razao Social, Moeda e Valor
@history 09/11/2026; Joni; Retorno CAOA: uma coluna de legenda (cores distintas) e coluna Status com tipo, posicao, import, financeiro e vinculo
@history 09/11/2026; Joni; Retorno CAOA: Dt Baixa do titulo a pagar (E2_BAIXA); usuario/data/hora tambem no chaveado
@history 09/11/2026; Joni; Retorno CAOA: titulo excluido nao aparece mais; Des/Chavear abre com o banco atual
@history 09/11/2026; Joni; Retorno CAOA: observacao gravada na parcela tambem no titulo INV (parcela do processo D)
@history 09/11/2026; Joni; Retorno CAOA: coluna Carta vira Vinculacoes ("L/C: numero/revisao" ou "FINIMP: contrato")
@history 10/11/2026; Joni; A receber do EIC09 (Claim, Garantia, Reembolso) no monitor: origem pelo P55_DSCOPE e titulo a receber excluido fora da lista
@history 10/11/2026; Joni; Retorno CAOA: colunas na ordem Prefixo, Titulo, Parcela
@history 10/11/2026; Joni; Retorno CAOA: titulo vinculado a carta de credito sai do verde para a cor da carta; releitura da linha atualiza Vinculacoes
@history 10/11/2026; Joni; Retorno CAOA: filtro com Exibir Liquidados/Baixados, Contas a Pagar e Contas a Receber
@history 10/11/2026; Joni; Retorno CAOA: bloqueio financeiro pela mesma regra dos filtros de pagamento da CAOA (E2_XBLOCKP preenchido ou E2_XSTAPRO P/R)
@history 11/11/2026; Joni; Retorno CAOA: legenda branca Baixa Parcial (saldo do titulo menor que o valor, ex.: PA com sobra na associacao); sai a legenda A Receber - titulo nao localizado
@history 11/11/2026; Joni; Retorno CAOA: Vinculacoes com Repatr. Compensado (P56_USUCOM preenchido) e botao Atualizar Dados (refaz a consulta atual sem abrir o filtro)
@history 12/11/2026; Joni; Retorno CAOA: saldo do PA pela SWB (a associacao PA x Invoice nao mexe no E2_SALDO): parcela F menos as parcelas D de pagamento antecipado (WB_INVOICE = processo do PA, mesma parcela); sobra = Baixa Parcial, sem sobra = Liquidado
@history 12/11/2026; Joni; Retorno CAOA: a linha da Invoice associada a um PA (P55_RECE2 = P55_RECE2A, P55_RECSE2 = titulo INV) mostra o titulo INV e nao o PA: INV pago pela compensacao fica Liquidado, so o PA fica Baixa Parcial
@history 13/11/2026; Joni; Retorno CAOA: a Invoice associada a um PA aparece uma vez so: a linha da associacao (P55_RECE2 = P55_RECE2A, P55_RECSE2 = titulo INV) sai da lista quando o titulo ja tem outra linha ativa que nao e associacao (inclusao da Invoice); sem essa linha, ou com bloqueio/chaveamento proprio, continua aparecendo
@history 25/11/2026; Joni; Chamado 001008: tela sem cortes em resolucao menor: a faixa Acoes tem altura fixa no topo (antes 15% da janela, que em tela baixa cortava os botoes) e a grade Rastros ocupa o resto da janela
@history 25/11/2026; Joni; Chamado 001011: botao Exportar (registros da grade, filtro atual, em Excel .xlsx e/ou PDF) e controle de usuarios pelo parametro FS_C012171 (Bloquear, Desbloquear e Des/Chavear so para os codigos do parametro, separados por |; vazio libera todos)
@history 08/12/2026; Joni; Chamado 001050: consulta de varias filiais (janela de filiais antes do filtro, coluna Filial, ordem por filial; Bloquear, Desbloquear e Des/Chavear gravam na filial de cada registro; Chavear confere o banco na filial de cada registro)
@history 08/12/2026; Joni; Chamado 001050: filtro com Tipo de processo (Claim, Garantia, Reembolso, Repatriamento), Referencia, Claim Number e NF Reembolso, para o Contas a Receber
@history 08/12/2026; Joni; Chamado 001050: rodape com os totais geral e selecionado, a pagar e a receber, por moeda, tambem na exportacao
@history 08/12/2026; Joni; Chamado 001050: botao Classificar (grava o P55_CLSFIN nos registros marcados) e coluna Classifica, quando o campo existe na P55
@history 09/12/2026; Joni; Chamado 001050: colunas Referencia, Claim Number, NF Reembolso e Serie NF Reembolso na grade e na exportacao (Excel e PDF)
/*/
//-------------------------------------------------------------------
User Function F0121606()
	Local aFilt := {}
	Local nQtd := 0
	Local aSize := FWGetDialogSize( oMainWnd )
	Local oDlgRS
	Local oFWLayer
	Local oLayBrw
	Local oPnlAco
	Local oPnlBrw
	Local nAltAco := 44	// altura da faixa Acoes (titulo da janela + botoes), a mesma em qualquer resolucao
	Local aFil := {}
	Local oPnlRod
	Local nPctRod := 0
	Local nMeio := 0
	Local nAltTxt := 0

	// chamado 001050 (08/12/2026): a janela de filiais vem antes do filtro
	aFil := F21606SFl({})
	If ValType(aFil) <> "A"
		Return NIL
	EndIf
	aFilt := F21606Flt()
	If aFilt == NIL
		Return NIL
	EndIf
	aFilt[14] := aFil

	cMarcaMon := GetMark()
	aFiltAt := aClone(aFilt)
	nQtd := F21606Car(aFilt)
	If nQtd <= 0
		F21606Fim()
		MsgInfo("Nenhum registro encontrado.", "EIC03")
		Return NIL
	EndIf

	cTitWnd				:= "Monitor Financeiro Import"

	oDlgRS				:= TDialog():New(                               ;
											aSize[1] + 005  ,           ;   // 1. nTop
											aSize[2] + 020  ,           ;   // 2. nLeft
											aSize[3] - 050  ,           ;   // 3. nBottom
											aSize[4] - 040  ,           ;   // 4. nRight
											cTitWnd         ,           ;   // 5. cCaption (Título)
											Nil             ,           ;   // 6. cUdo (Vazio)
											DS_MODALFRAME   ,           ;   // 7. nStyle
											, , , , ,       ,           ;   // 8 ao 13 (Vazios)
											.T.                         ;   // 14. lPixel
										)

	// chamado 001008 (25/11/2026): em tela baixa a linha HEADER (15% da janela) ficava menor que os botoes e
	// eles saiam cortados. Agora a faixa das acoes tem altura fixa no topo (nAltAco) e a grade ocupa o resto.
	oPnlAco				:= TPanel():New(0, 0, "", oDlgRS, , , , , , 0, nAltAco, .F., .F.)
	oPnlAco:Align		:= CONTROL_ALIGN_TOP
	oPnlBrw				:= TPanel():New(0, 0, "", oDlgRS, , , , , , 0, 0, .F., .F.)
	oPnlBrw:Align		:= CONTROL_ALIGN_ALLCLIENT

	oFwLayer    		:= FwLayer():New()
	oFwLayer:init(oPnlAco,.F.)
	//---

	oFWLayer:addLine(   "HEADER"	,100	    ,.F.		                                                                        				)
	oFWLayer:addCollumn("ACOES"		,100	    ,.T.	                    ,"HEADER"                                            					)
	oFWLayer:addWindow( "ACOES"		,"WIN2"	    ,"Ações"	                ,100	    ,.F.	,.T.	,{||}	,"HEADER"	    ,Nil				)
	//---

	//---
	oPanel_B    		:= oFWLayer:getWinPanel("ACOES"	,"WIN2"	,"HEADER"	                                                  						)

	oButton1			:= TButton():New( 002  ,002    ,"Bloquear"		,oPanel_B	,{|| F21606Run("BL") 	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.    	)
	oButton1:cToolTip   := "Bloquear os títulos marcados (pede o motivo)"
	
	oButton2			:= TButton():New( 002  ,070    ,"Desbloquear"	,oPanel_B	,{||  F21606Run("DB") 	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton2:cToolTip  := "Desbloquear os títulos marcados (pede o motivo)"
	
	oButton3            := TButton():New( 002  ,138    ,"Des/Chavear"		,oPanel_B	,{|| F21606Run("CH")	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton3:cToolTip   := "Chavear com um banco ou tirar o chaveamento dos títulos marcados"

	oButton4            := TButton():New( 002  ,206    ,"Nova consulta"	,oPanel_B	,{|| F21606NC()			}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton4:cToolTip   := "Escolher as filiais, abrir o filtro e consultar de novo"

	oButton6            := TButton():New( 002  ,274    ,"Atualizar Dados"	,oPanel_B	,{|| F21606AD()			}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton6:cToolTip   := "Refazer a consulta atual (mesmas filiais e mesmo filtro)"

	// chamado 001011 (25/11/2026): extracao dos dados da grade (filtro atual) em Excel e PDF
	oButton7            := TButton():New( 002  ,342    ,"Exportar"		,oPanel_B	,{|| F21606Exp()		}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton7:cToolTip   := "Exportar os registros da grade (filtro atual) para Excel e/ou PDF"

	// chamado 001050 (08/12/2026): classificacao financeira dos registros marcados
	oButton8            := TButton():New( 002  ,410    ,"Classificar"	,oPanel_B	,{|| F21606Cla()		}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton8:cToolTip   := "Informar a classificação financeira dos registros marcados"

	oButton5            := TButton():New( 002  ,478    ,"Sair"			,oPanel_B	,{|| oDlgRS:End()		}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton5:cToolTip   := "Fechar o monitor"

	oLayBrw				:= FwLayer():New()
	oLayBrw:init(oPnlBrw,.F.)
	// chamado 001050 (08/12/2026): rodape com os totais, abaixo da grade. Altura em pontos, passada ao FwLayer em
	// percentual da area; em tela estreita cada total pode ocupar duas linhas
	nMeio				:= Int(((aSize[4] - 40) - (aSize[2] + 20)) / 4)
	nAltTxt				:= IIf(nMeio < 300, 15, 8)
	nPctRod				:= Min(40, Int(100 * (nAltTxt * 2 + 10) * 2 / Max(aSize[3] - aSize[1] - 175, 100)) + 1)
	oLayBrw:addLine(    "BROWSER"	,100 - nPctRod	,.F.			                                                                            	)
	oLayBrw:addCollumn( "BRWVINC"	,100	    ,.T.	             	,"BROWSER"                                                      			)
	oLayBrw:addWindow(  "BRWVINC"	,"WIN3"	    ,"Rastros"	            ,100	    ,.F.	,.T.	,{||}	,"BROWSER"  ,Nil                    	)

	oLayBrw:addLine(    "RODAPE"	,nPctRod	,.F.			                                                                            	)
	oLayBrw:addCollumn( "TOTAIS"	,100	    ,.T.	             	,"RODAPE"                                                       			)
	oPnlRod				:= oLayBrw:getColPanel("TOTAIS"	,"RODAPE")
	aSayTot				:= {}
	aAdd(aSayTot, TSay():New(002          , 006  , {|| ""}, oPnlRod, , , , , , .T., , , nMeio - 12, nAltTxt))
	aAdd(aSayTot, TSay():New(004 + nAltTxt, 006  , {|| ""}, oPnlRod, , , , , , .T., , , nMeio - 12, nAltTxt))
	aAdd(aSayTot, TSay():New(002          , nMeio, {|| ""}, oPnlRod, , , , , , .T., , , nMeio - 12, nAltTxt))
	aAdd(aSayTot, TSay():New(004 + nAltTxt, nMeio, {|| ""}, oPnlRod, , , , , , .T., , , nMeio - 12, nAltTxt))

	oPanel_C 	        := oLayBrw:getWinPanel("BRWVINC"	,"WIN3"	,"BROWSER"	)

	F21606BR(oPanel_C)
	F21606Tot()
	oDlgRS:Activate()	
	F21606Fim()

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Run
Valida o lote e grava uma linha P55 por titulo aceito.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@param cAcao, character, BL, DB ou CH
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Run(cAcao)
	Local aMarc := {}
	Local cEst := ""
	Local cNome := ""
	Local cPar := ""
	Local cBco := ""
	Local cMot := ""
	Local cNovo := ""
	Local lPede := .F.
	Local lObr := .F.
	Local lSegue := .F.
	Local nI := 0
	Local nOk := 0
	Local nFal := 0
	Local nIni := 0
	Local nFim := 0
	Local cIni := ""
	Local cLog := ""
	Local aLin := {}
	Local aGrv := {}
	Local aFora := {}
	Local cSemAc := ""

	Default cAcao := ""

	If Select("E3MON") == 0
		Return NIL
	EndIf

	// chamado 001011 (25/11/2026): Bloquear, Desbloquear e Des/Chavear so para os usuarios do FS_C012171
	// (vazio ou inexistente = todos). Os parametros por acao (FS_C012163/4/5, vazios na entrega) continuam
	// valendo depois dele. A permissao e conferida antes da marcacao, para o aviso sair logo no clique.
	If !F21606Perm("FS_C012171")
		F21606NPm(cAcao, "FS_C012171")
		Return NIL
	EndIf
	Do Case
		Case cAcao == "BL"
			cPar := "FS_C012163"
		Case cAcao == "DB"
			cPar := "FS_C012164"
		Otherwise
			cPar := "FS_C012165"
	EndCase
	If !F21606Perm(cPar)
		F21606NPm(cAcao, cPar)
		Return NIL
	EndIf

	aMarc := F21606Mar()
	If Len(aMarc) == 0
		MsgAlert("Selecione ao menos um registro.", "EIC03")
		Return NIL
	EndIf
	If F21606Rep(aMarc)
		MsgAlert("Titulo a receber de repatriamento nao tem bloqueio.", "EIC03")
		Return NIL
	EndIf
	If F21606Crt(aMarc)
		MsgAlert("Carta de credito nao tem bloqueio.", "EIC03")
		Return NIL
	EndIf

	cEst := aMarc[1][2]
	If !F21606Igu(aMarc, cEst)
		MsgAlert("Registros com status diferentes. Nada foi gravado.", "EIC03")
		Return NIL
	EndIf
	If F21606Dup(aMarc)
		MsgAlert("Registro duplicado na marcacao. Nada foi gravado.", "EIC03")
		Return NIL
	EndIf

	// chamado 001050: a consulta mostra todas as filiais; a acao so vale nas filiais do cadastro do usuario
	cSemAc := F21606Acs(aMarc)
	If !Empty(cSemAc)
		MsgAlert("Você não tem acesso a esta(s) filial(is) dos registros selecionados:" + CRLF + CRLF + cSemAc + CRLF + "Nada foi gravado.", "EIC03")
		Return NIL
	EndIf

	lSegue := F21606Mat(cAcao, cEst, @cNome, @cPar, @cNovo, @lPede, @lObr)
	If !lSegue
		MsgAlert("Nao e possivel realizar a acao para este status.", "EIC03")
		Return NIL
	EndIf
	// chaveado: o banco ja vem preenchido com o atual (retorno CAOA 09/11/2026)
	cBco := IIf(cEst == "C", aMarc[1][21], "")
	If !F21606Dig(lPede, lObr, @cBco, @cMot)
		Return NIL
	EndIf

	// chaveado: banco vazio tira o chaveamento; preenchido troca o banco (cenario 009 da MIT)
	If cAcao == "CH" .And. cEst == "C"
		If Empty(cBco)
			cNome := "Deschavear"
			cNovo := ""
		Else
			cNome := "Trocar banco"
			cNovo := "C"
		EndIf
	EndIf
	If cAcao == "BL" .Or. cAcao == "DB"
		cBco := ""
	EndIf
	// chamado 001050: o banco tem que existir na filial de cada registro; aFora = registros das filiais sem o banco
	If !Empty(cBco) .And. !F21606BcF(cBco, @aMarc, @aFora)
		Return NIL
	EndIf

	nIni := Seconds()
	cIni := DToC(Date()) + " " + Time()
	For nI := 1 To Len(aMarc)
		// Bloquear, Chavear e Trocar banco: so titulo em aberto (MIT)
		If !Empty(cNovo) .And. F21606Bxd(aMarc[nI])
			aGrv := {.F., 0, "Titulo baixado: acao nao permitida."}
		Else
			// chamado 001050: grava na filial do registro
			aGrv := F21606NaF(aMarc[nI][22], {|| F21606Grv(aMarc[nI][1], cAcao, cNome, cNovo, cBco, cMot)})
		EndIf
		If aGrv[1]
			nOk := nOk + 1
			If "Falha ao gravar observacao da parcela" $ aGrv[3]
				aAdd(aLin, F21606Det(aMarc[nI], cBco, cMot, "Sucesso", aGrv[3]))
			Else
				aAdd(aLin, F21606Det(aMarc[nI], cBco, cMot, "Sucesso", "Registro atualizado com sucesso."))
			EndIf
			F21606Atu(aMarc[nI], aGrv[2], cNovo, cBco)
		Else
			nFal := nFal + 1
			aAdd(aLin, F21606Det(aMarc[nI], cBco, cMot, "Falha", aGrv[3]))
			F21606NaF(aMarc[nI][22], {|| F21606Fal(aMarc[nI][1], cAcao, cNome, cMot, aGrv[3])})
		EndIf
	Next nI
	For nI := 1 To Len(aFora)
		aAdd(aLin, F21606Det(aFora[nI], cBco, cMot, "Nao processado", "Banco nao cadastrado na filial."))
	Next nI

	nFim := Seconds()
	If nFim < nIni
		nFim += 86400
	EndIf
	cLog := F21606Cab(cNome, cIni, nFim - nIni, nOk, nFal, aLin)
	F21606Log(cLog)
	F21606Tot()
	dbSelectArea("E3MON")
	If ValType(oBrw) == "O"
		oBrw:Refresh()
	EndIf

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Flt
Filtro inicial. Cancelar devolve NIL. Desde o chamado 001050 e uma janela
propria no lugar do ParamBox, que nao habilita opcoes conforme as outras:
tipos de processo so com Contas a Receber; Referencia com qualquer tipo,
Claim Number com Claim e NF Reembolso com Reembolso; Contas a Receber nao
sai com tipo de processo marcado (F21606Hab).

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.4.0
@return array, 21 posicoes ou NIL (1 a 3 PO/PI, Embarque e Invoice; 4 a 7 emissao e vencimento; 8 a 10 listas; 11 exibe liquidados; 12 a pagar; 13 a receber; 14 filiais; 15 a 18 Claim, Garantia, Reembolso e Repatriamento; 19 Referencia; 20 Claim Number; 21 NF Reembolso)
/*/
//-------------------------------------------------------------------
Static Function F21606Flt()
	Local dVazio := CToD("")
	Local aVal := {.T., .T., .T., dVazio, dVazio, dVazio, dVazio, "", "", "", .F., .T., .T., {}, .F., .F., .F., .F., Space(50), Space(30), Space(20)}
	Local aObj := Array(8)
	Local oDlg
	Local oGet
	Local lOk := .F.
	Local nI := 0

	DEFINE MSDIALOG oDlg TITLE "Filtro - Bloqueio de pagamento" FROM 0, 0 TO 465, 790 PIXEL

	@ 004, 006 GROUP oGet TO 025, 390 PROMPT "Exibir registros com" OF oDlg PIXEL
	@ 012, 014 CHECKBOX oGet VAR aVal[1] PROMPT "PO/PI"    SIZE 060, 009 OF oDlg PIXEL
	@ 012, 134 CHECKBOX oGet VAR aVal[2] PROMPT "Embarque" SIZE 060, 009 OF oDlg PIXEL
	@ 012, 254 CHECKBOX oGet VAR aVal[3] PROMPT "Invoice"  SIZE 060, 009 OF oDlg PIXEL

	@ 031, 006 SAY "Emissao de"     SIZE 050, 008 OF oDlg PIXEL
	@ 029, 056 MSGET oGet VAR aVal[4] SIZE 060, 010 OF oDlg PIXEL HASBUTTON
	@ 031, 134 SAY "Emissao ate"    SIZE 050, 008 OF oDlg PIXEL
	@ 029, 184 MSGET oGet VAR aVal[5] SIZE 060, 010 OF oDlg PIXEL HASBUTTON
	@ 047, 006 SAY "Vencimento de"  SIZE 050, 008 OF oDlg PIXEL
	@ 045, 056 MSGET oGet VAR aVal[6] SIZE 060, 010 OF oDlg PIXEL HASBUTTON
	@ 047, 134 SAY "Vencimento ate" SIZE 050, 008 OF oDlg PIXEL
	@ 045, 184 MSGET oGet VAR aVal[7] SIZE 060, 010 OF oDlg PIXEL HASBUTTON

	@ 062, 006 SAY "PO/PI"    SIZE 120, 008 OF oDlg PIXEL
	@ 062, 136 SAY "Embarque" SIZE 120, 008 OF oDlg PIXEL
	@ 062, 266 SAY "Invoice"  SIZE 120, 008 OF oDlg PIXEL
	@ 070, 006 GET oGet VAR aVal[8]  MEMO SIZE 124, 038 OF oDlg PIXEL
	@ 070, 136 GET oGet VAR aVal[9]  MEMO SIZE 124, 038 OF oDlg PIXEL
	@ 070, 266 GET oGet VAR aVal[10] MEMO SIZE 124, 038 OF oDlg PIXEL

	// retorno CAOA 10/11/2026: liquidados/baixados so quando pedido; Contas a Pagar e a Receber
	@ 114, 014 CHECKBOX oGet    VAR aVal[11] PROMPT "Exibir Liquidados/Baixados" SIZE 100, 009 OF oDlg PIXEL
	@ 114, 134 CHECKBOX oGet    VAR aVal[12] PROMPT "Contas a Pagar"   SIZE 090, 009 OF oDlg PIXEL
	@ 114, 254 CHECKBOX aObj[1] VAR aVal[13] PROMPT "Contas a Receber" SIZE 090, 009 OF oDlg PIXEL ON CLICK F21606Hab(aVal, aObj)

	// chamado 001050 (08/12/2026)
	@ 128, 006 GROUP oGet TO 205, 390 PROMPT "Contas a Receber - Tipo de processo (nenhum marcado = todos)" OF oDlg PIXEL
	@ 140, 014 CHECKBOX aObj[2] VAR aVal[15] PROMPT "Claim"         SIZE 070, 009 OF oDlg PIXEL ON CLICK F21606Hab(aVal, aObj)
	@ 140, 104 CHECKBOX aObj[3] VAR aVal[16] PROMPT "Garantia"      SIZE 070, 009 OF oDlg PIXEL ON CLICK F21606Hab(aVal, aObj)
	@ 140, 194 CHECKBOX aObj[4] VAR aVal[17] PROMPT "Reembolso"     SIZE 070, 009 OF oDlg PIXEL ON CLICK F21606Hab(aVal, aObj)
	@ 140, 284 CHECKBOX aObj[5] VAR aVal[18] PROMPT "Repatriamento" SIZE 070, 009 OF oDlg PIXEL ON CLICK F21606Hab(aVal, aObj)
	@ 157, 014 SAY "Referência"   SIZE 050, 008 OF oDlg PIXEL
	@ 155, 066 MSGET aObj[6] VAR aVal[19] SIZE 200, 010 OF oDlg PIXEL
	@ 173, 014 SAY "Claim Number" SIZE 050, 008 OF oDlg PIXEL
	@ 171, 066 MSGET aObj[7] VAR aVal[20] SIZE 130, 010 OF oDlg PIXEL
	@ 189, 014 SAY "NF Reembolso" SIZE 050, 008 OF oDlg PIXEL
	@ 187, 066 MSGET aObj[8] VAR aVal[21] SIZE 090, 010 OF oDlg PIXEL

	aObj[1]:cToolTip := "Com tipo de processo marcado, Contas a Receber não pode ser desmarcado"

	TButton():New(212, 280, "Ok"      , oDlg, {|| IIf(F21606FVl(aVal), (lOk := .T., oDlg:End()), NIL)}, 050, 014, , , .F., .T., .F., , .F., , , .F.)
	TButton():New(212, 340, "Cancelar", oDlg, {|| oDlg:End()}, 050, 014, , , .F., .T., .F., , .F., , , .F.)

	ACTIVATE MSDIALOG oDlg CENTERED ON INIT F21606Hab(aVal, aObj)

	If !lOk
		Return NIL
	EndIf

	For nI := 8 To 10
		aVal[nI] := Upper(cValToChar(aVal[nI]))
	Next nI
	For nI := 19 To 21
		aVal[nI] := Upper(AllTrim(cValToChar(aVal[nI])))
	Next nI

Return aVal

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606FVl
Confere o filtro no Ok: Contas a Pagar, Contas a Receber ou os dois.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aVal, array, valores da janela (F21606Flt)
@return logical, .T. se pode seguir
/*/
//-------------------------------------------------------------------
Static Function F21606FVl(aVal)

	If !aVal[12] .And. !aVal[13]
		MsgAlert("Marque Contas a Pagar, Contas a Receber ou os dois.", "EIC03")
		Return .F.
	EndIf

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Hab
Habilita as opcoes do filtro conforme o que esta marcado (chamado 001050).
O campo que desabilita perde o conteudo.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aVal, array, valores da janela (F21606Flt)
@param aObj, array, 1 Contas a Receber, 2 a 5 tipos, 6 Referencia, 7 Claim Number, 8 NF Reembolso
@return logical
/*/
//-------------------------------------------------------------------
Static Function F21606Hab(aVal, aObj)
	Local lTip := .F.
	Local nI := 0

	lTip := aVal[13] .And. (aVal[15] .Or. aVal[16] .Or. aVal[17] .Or. aVal[18])
	If !lTip
		aVal[19] := Space(50)
	EndIf
	If !lTip .Or. !aVal[15]
		aVal[20] := Space(30)
	EndIf
	If !lTip .Or. !aVal[17]
		aVal[21] := Space(20)
	EndIf
	F21606HbO(aObj[1], !lTip)
	For nI := 2 To 5
		F21606HbO(aObj[nI], aVal[13])
	Next nI
	F21606HbO(aObj[6], lTip)
	F21606HbO(aObj[7], lTip .And. aVal[15])
	F21606HbO(aObj[8], lTip .And. aVal[17])

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606HbO
Habilita ou desabilita um controle do filtro.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param oObj, object, controle
@param lHab, logical, .T. habilita
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606HbO(oObj, lHab)

	If ValType(oObj) <> "O"
		Return NIL
	EndIf
	If lHab
		oObj:Enable()
	Else
		oObj:Disable()
	EndIf
	oObj:Refresh()

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606SFl
Janela de filiais da consulta (chamado 001050), antes do filtro: filiais do
grupo logado (SYS_COMPANY), com Marcar Tudo e Desmarcar Tudo. Na abertura vem
marcadas as da mesma empresa da filial logada (ex.: 2010); na Nova consulta,
as da consulta atual.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aAtu, array, filiais da consulta atual (vazio = abertura)
@return array, filiais marcadas, ou NIL se cancelou
/*/
//-------------------------------------------------------------------
Static Function F21606SFl(aAtu)
	Local aLst := {}
	Local aRet := {}
	Local aCols := {}
	Local oDlg
	Local oPnCim
	Local oPnBai
	Local oPnGrd
	Local oBrwF
	Local oCol
	Local lOk := .F.
	Local nI := 0

	Default aAtu := {}

	aLst := F21606Fls(aAtu)

	DEFINE MSDIALOG oDlg TITLE "Filiais da consulta" FROM 0, 0 TO 440, 700 PIXEL

	oPnCim := TPanel():New(0, 0, "", oDlg, , , , , , 0, 018, .F., .F.)
	oPnCim:Align := CONTROL_ALIGN_TOP
	oPnBai := TPanel():New(0, 0, "", oDlg, , , , , , 0, 020, .F., .F.)
	oPnBai:Align := CONTROL_ALIGN_BOTTOM
	oPnGrd := TPanel():New(0, 0, "", oDlg, , , , , , 0, 0, .F., .F.)
	oPnGrd:Align := CONTROL_ALIGN_ALLCLIENT

	TButton():New(003, 004, "Marcar Tudo"   , oPnCim, {|| F21606FMk(aLst, 0, .T.), oBrwF:Refresh()}, 060, 012, , , .F., .T., .F., , .F., , , .F.)
	TButton():New(003, 070, "Desmarcar Tudo", oPnCim, {|| F21606FMk(aLst, 0, .F.), oBrwF:Refresh()}, 060, 012, , , .F., .T., .F., , .F., , , .F.)
	TButton():New(004, 220, "Confirmar"     , oPnBai, {|| IIf(F21606FQt(aLst) > 0, (lOk := .T., oDlg:End()), MsgAlert("Marque ao menos uma filial.", "EIC03"))}, 060, 013, , , .F., .T., .F., , .F., , , .F.)
	TButton():New(004, 286, "Cancelar"      , oPnBai, {|| oDlg:End()}, 060, 013, , , .F., .T., .F., , .F., , , .F.)

	oBrwF := FWBrowse():New()
	oBrwF:SetOwner(oPnGrd)
	oBrwF:SetDataArray()
	oBrwF:SetArray(aLst)
	oBrwF:DisableConfig()
	oBrwF:DisableReport()
	oBrwF:DisableFilter()
	oBrwF:AddMarkColumns( ;
		{|| IIf(aLst[Max(oBrwF:At(), 1)][1], "LBOK", "LBNO")}, ;
		{|| F21606FMk(aLst, oBrwF:At(), !aLst[Max(oBrwF:At(), 1)][1]), oBrwF:LineRefresh()}, ;
		{|| F21606FMk(aLst, 0, F21606FQt(aLst) < Len(aLst)), oBrwF:Refresh()} )
	oCol := FWBrwColumn():New()
	oCol:SetData({|| aLst[Max(oBrwF:At(), 1)][2]})
	oCol:SetTitle("Filial")
	oCol:SetSize(12)
	oCol:SetDecimal(0)
	aAdd(aCols, oCol)
	oCol := FWBrwColumn():New()
	oCol:SetData({|| aLst[Max(oBrwF:At(), 1)][3]})
	oCol:SetTitle("Nome")
	oCol:SetSize(40)
	oCol:SetDecimal(0)
	aAdd(aCols, oCol)
	oBrwF:SetColumns(aCols)
	oBrwF:Activate()

	ACTIVATE MSDIALOG oDlg CENTERED

	If !lOk
		Return NIL
	EndIf
	For nI := 1 To Len(aLst)
		If aLst[nI][1]
			aAdd(aRet, aLst[nI][2])
		EndIf
	Next nI

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Fls
Filiais do grupo logado (SYS_COMPANY, pelo FWLoadSM0), em ordem de codigo.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aAtu, array, filiais que vem marcadas (vazio = as da mesma empresa da filial logada)
@return array, {marcada, codigo, nome, usuario tem acesso}
/*/
//-------------------------------------------------------------------
Static Function F21606Fls(aAtu)
	Local aSM0 := FWLoadSM0()
	Local aLst := {}
	Local cEmpF := AllTrim(FWCompany())
	Local cFilX := ""
	Local lMar := .F.
	Local nI := 0

	Default aAtu := {}

	For nI := 1 To Len(aSM0)
		If AllTrim(aSM0[nI][1]) <> AllTrim(cEmpAnt)
			Loop
		EndIf
		cFilX := PadR(aSM0[nI][2], Len(cFilAnt))
		If Len(aAtu) > 0
			lMar := aScan(aAtu, {|x| x == cFilX}) > 0
		Else
			lMar := cFilX == cFilAnt .Or. (!Empty(cEmpF) .And. Left(cFilX, Len(cEmpF)) == cEmpF)
		EndIf
		aAdd(aLst, {lMar, cFilX, AllTrim(aSM0[nI][7]), Len(aSM0[nI]) < 11 .Or. ValType(aSM0[nI][11]) <> "L" .Or. aSM0[nI][11]})
	Next nI
	If Len(aLst) == 0
		aAdd(aLst, {.T., cFilAnt, AllTrim(FWFilialName(cEmpAnt, cFilAnt)), .T.})
	EndIf
	aSort(aLst, , , {|x, y| x[2] < y[2]})

Return aLst

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606FMk
Marca ou desmarca uma filial da janela, ou todas.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aLst, array, F21606Fls
@param nLin, numeric, linha (0 = todas)
@param lMar, logical, .T. marca
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606FMk(aLst, nLin, lMar)
	Local nI := 0

	For nI := 1 To Len(aLst)
		If nLin == 0 .Or. nLin == nI
			aLst[nI][1] := lMar
		EndIf
	Next nI

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606FQt
Quantidade de filiais marcadas na janela.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aLst, array, F21606Fls
@return numeric
/*/
//-------------------------------------------------------------------
Static Function F21606FQt(aLst)
	Local nQtd := 0

	aEval(aLst, {|x| nQtd += IIf(x[1], 1, 0)})

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606NaF
Executa um bloco com a filial corrente trocada (cFilAnt, cNumEmp e SM0) e
volta para a filial logada, tambem em caso de erro (chamado 001050).

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param cFil, character, filial
@param bAcao, block, o que executar
@return variant, retorno do bloco
/*/
//-------------------------------------------------------------------
Static Function F21606NaF(cFil, bAcao)
	Local cFilLog := cFilAnt
	Local xRet := NIL
	Local bErro := NIL

	If Empty(cFil) .Or. PadR(cFil, Len(cFilAnt)) == cFilAnt
		Return Eval(bAcao)
	EndIf

	bErro := ErrorBlock({|oErr| F21606TrF(cFilLog), Eval(bErro, oErr)})
	F21606TrF(cFil)
	xRet := Eval(bAcao)
	F21606TrF(cFilLog)
	ErrorBlock(bErro)

Return xRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606TrF
Troca a filial corrente (cFilAnt, cNumEmp e SM0).

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param cFil, character, filial
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606TrF(cFil)

	cFilAnt := PadR(cFil, Len(cFilAnt))
	If Type("cNumEmp") == "C"
		cNumEmp := cEmpAnt + cFilAnt
	EndIf
	SM0->(DbSeek(cEmpAnt + cFilAnt))

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Acs
Filiais dos registros marcados que nao estao no acesso do usuario (chamado 001050).

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aMarc, array, linhas marcadas (F21606Mar)
@return character, uma filial por linha, ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21606Acs(aMarc)
	Local aLst := F21606Fls({})
	Local cTxt := ""
	Local nI := 0

	For nI := 1 To Len(aLst)
		If !aLst[nI][4] .And. aScan(aMarc, {|x| x[22] == aLst[nI][2]}) > 0
			cTxt += AllTrim(aLst[nI][2]) + " - " + aLst[nI][3] + CRLF
		EndIf
	Next nI

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Dt
Normaliza o retorno de data do ParamBox.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@param xVal, variant, data ou caractere
@return date
/*/
//-------------------------------------------------------------------
Static Function F21606Dt(xVal)
	Local dRet := CToD("")

	If ValType(xVal) == "D"
		dRet := xVal
	ElseIf ValType(xVal) == "C"
		dRet := CToD(AllTrim(xVal))
	EndIf

Return dRet

//-------------------------------------------------------------------
/*/{Protheus.doc} RetValLog
Normaliza o retorno logico do ParamBox.

@type static function
@author Pedro Henrique
@since 04/11/2026
@version 1.0.0
@param xVal, variant, logico ou caractere
@return logical
/*/
//-------------------------------------------------------------------
Static Function RetValLog(xVal)
	Local lRet := .F.
	Local cVal := ""

	If ValType(xVal) == "L"
		lRet := xVal
	ElseIf ValType(xVal) == "N"
		lRet := xVal == 1
	ElseIf ValType(xVal) == "C"
		cVal := Upper(AllTrim(xVal))
		lRet := cVal == "T" .Or. cVal == ".T." .Or. cVal == "S" .Or. cVal == "1"
	EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606In
Monta lista IN a partir de valores separados por virgula, ponto e virgula ou quebra de linha.

@type static function
@author Pedro Henrique
@since 13/10/2026
@version 1.0.0
@param cLista, character, Valores separados por , ; ou CRLF
@return character, ('A','B') ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21606In(cLista)
	Local aItens := {}
	Local cNorm := ""
	Local cItem := ""
	Local nI := 0

	Default cLista := ""

	cNorm := cValToChar(cLista)
	cNorm := StrTran(cNorm, Chr(13) + Chr(10), ";")
	cNorm := StrTran(cNorm, Chr(13), ";")
	cNorm := StrTran(cNorm, Chr(10), ";")
	cNorm := StrTran(cNorm, ",", ";")
	aItens := StrTokArr(cNorm, ";")
	cNorm := ""

	For nI := 1 To Len(aItens)
		cItem := StrTran(Upper(AllTrim(aItens[nI])), "'", "''")
		If !Empty(cItem)
			If !Empty(cNorm)
				cNorm += ";"
			EndIf
			cNorm += cItem
		EndIf
	Next nI

	If Empty(cNorm)
		Return ""
	EndIf

Return FormatIn(cNorm, ";")

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Car
Cria a temporaria E3MON e carrega via INSERT SELECT.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 2.0.0
@param aFilt, array, filtros
@return numeric, quantidade
/*/
//-------------------------------------------------------------------
Static Function F21606Car(aFilt)
	Local nQtd := 0
	Local aStru := {}
	Local lNova := .F.

	Default aFilt := {}

	lNova := ValType(oTmp) <> "O"
	If lNova
		aStru := { ;
			{"OK", "C", 2, 0}, ;
			{"BLOQUE", "C", 2, 0}, ;
			{"POPI", "C", 30, 0}, ;
			{"EMBARQ", "C", 30, 0}, ;
			{"INVOIC", "C", 30, 0}, ;
			{"NUMERO", "C", 9, 0}, ;
			{"PREFIX", "C", 3, 0}, ;
			{"PARCEL", "C", 2, 0}, ;
			{"TIPO", "C", 3, 0}, ;
			{"EMISSA", "D", 8, 0}, ;
			{"VENCTO", "D", 8, 0}, ;
			{"RECP55", "N", 10, 0}, ;
			{"RECWB", "N", 10, 0}, ;
			{"RECE2", "N", 10, 0}, ;
			{"RECSE2", "N", 10, 0}, ;
			{"FILORI", "C", 10, 0}, ;
			{"FORN", "C", 6, 0}, ;
			{"LOJA", "C", 2, 0}, ;
			{"ORIGEM", "C", 30, 0}, ;
			{"CARTA", "C", 40, 0}, ;
			{"OPERAC", "C", 2, 0}, ;
			{"RECE1", "N", 10, 0}, ;
			{"NOMUSR", "C", 50, 0}, ;
			{"DTACAO", "D", 8, 0}, ;
			{"HORA", "C", 8, 0}, ;
			{"BLQFIN", "C", 1, 0}, ;
			{"CHAVEA", "C", 30, 0}, ;
			{"DTBAIX", "D", 8, 0}, ;
			{"POSIC", "C", 1, 0}, ;
			{"CODCF", "C", 8, 0}, ;
			{"LOJCF", "C", 4, 0}, ;
			{"NOMCF", "C", 40, 0}, ;
			{"MOEDA", "C", 5, 0}, ;
			{"VALOR", "N", 17, 2}, ;
			{"VINC", "C", 1, 0}, ;
			{"FILIAL", "C", 10, 0}, ;
			{"TITKEY", "C", 14, 0}, ;
			{"CLSFIN", "C", 30, 0}, ;
				{"REFER", "C", 50, 0}, ;
				{"NRCLAI", "C", 30, 0}, ;
				{"NFREEM", "C", 20, 0}, ;
				{"SERREE", "C", 3, 0} }
		If Select("E3MON") > 0
			E3MON->(dbCloseArea())
		EndIf
		Begin Sequence
			oTmp := FWTemporaryTable():New("E3MON")
			oTmp:SetFields(aStru)
			oTmp:Create()
		Recover
			oTmp := Nil
		End Sequence
		If ValType(oTmp) <> "O" .Or. Select("E3MON") == 0
			Return 0
		EndIf
	EndIf

	FWMsgRun(, {|oSay| CursorWait(), nQtd := F21606CFl(aFilt, oSay), CursorArrow()}, "Aguarde...", "Atualizando Dados no Browser")

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606CFl
Carga da E3MON, uma filial por vez e em ordem de filial (chamado 001050). A
consulta de cada filial e montada com ela como filial corrente, para cada
tabela usar a sua filial (P55, P56, SWB e SW2 exclusivas; SE1, SE2 e
cadastros compartilhados).

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param aFilt, array, filtros (posicao 14 = filiais)
@param oSay, object, mensagem do FWMsgRun
@return numeric, quantidade
/*/
//-------------------------------------------------------------------
Static Function F21606CFl(aFilt, oSay)
	Local aFil := {}
	Local cQuery := ""
	Local nQtd := 0
	Local nI := 0

	If Len(aFilt) >= 14 .And. Len(aFilt[14]) > 0
		aFil := aFilt[14]
	Else
		aFil := {cFilAnt}
	EndIf

	If oSay <> Nil
		oSay:cCaption := "Carregando dados na temporaria"
		ProcessMessages()
	EndIf

	oTmp:Zap()
	For nI := 1 To Len(aFil)
		cQuery := F21606NaF(aFil[nI], {|| F21606Qry(aFilt)})
		If !F21606Ins(cQuery, aFilt)
			Return 0
		EndIf
	Next nI

	dbSelectArea("E3MON")
	E3MON->(dbGoTop())
	nQtd := E3MON->(RecCount())
	If nQtd <= 0 .And. !E3MON->(Eof())
		nQtd := 1
	EndIf

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Qry
SELECT da grade E3MON, com joins e filtro ja aplicados.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.1.1
@param aFilt, array, filtros
@return character, consulta
/*/
//-------------------------------------------------------------------
Static Function F21606Qry(aFilt)
	Local cQuery := ""
	Local cFil := ""
	Local cFilW2 := ""
	Local cAlvo := ""
	Local cEmb := ""
	Local cInv := ""
	Local cVen := ""
	Local cEmi := ""
	Local cDtVaz := ""
	Local cFilP56 := ""
	Local cInvD := ""
	Local cFilYF := ""
	Local cFilA2 := ""
	Local cFilA1 := ""
	Local cAte := ""
	Local nTam := 0

	Default aFilt := {}

	cFilYF := StrTran(xFilial("SYF"), "'", "''")
	cFilA2 := StrTran(xFilial("SA2"), "'", "''")
	cFilA1 := StrTran(xFilial("SA1"), "'", "''")
	cFil := StrTran(xFilial("P55"), "'", "''")
	cFilW2 := StrTran(xFilial("SW2"), "'", "''")
	cFilP56 := StrTran(xFilial("P56"), "'", "''")
	cDtVaz := Space(8)
	// invoice do titulo INV: vem da parcela de cambio do processo D (o INV nasce na P55 sem P55_RECWB) - 08/11/2026
	cInvD := "(SELECT MIN(TRIM(SWBI.WB_INVOICE)) FROM " + RetSqlName("SWB") + " SWBI WHERE SWBI.D_E_L_E_T_ = ' ' "
	cInvD += "AND SWBI.WB_FILIAL = '" + StrTran(xFilial("SWB"), "'", "''") + "' AND SWBI.WB_PO_DI = 'D' "
	cInvD += "AND TRIM(SWBI.WB_HAWB) = TRIM(P55.P55_W6HAWB) AND TRIM(SWBI.WB_NUMDUP) = TRIM(P55.P55_NUMSE2) "
	cInvD += "AND SWBI.WB_FORN = P55.P55_FORN AND SWBI.WB_LOJA = P55.P55_LOJA AND TRIM(SWBI.WB_PARCELA) = TRIM(P55.P55_WBPARC))"
	nTam := TamSX3("W2_PO_NUM")[1]
	cEmi := "CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN SE2.E2_EMISSAO WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN SE1.E1_EMISSAO WHEN TRIM(P55.P55_OPERAC) = '3' THEN P55.P55_DATA ELSE '" + cDtVaz + "' END"
	cVen := "CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN SE2.E2_VENCTO WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN SE1.E1_VENCTO WHEN SWB.R_E_C_N_O_ IS NOT NULL THEN SWB.WB_DT_VEN ELSE '" + cDtVaz + "' END"

	cQuery := "SELECT '  ' AS OK, " + CRLF
	cQuery += "SUBSTR(P55.P55_BLOQUE, 1, 2) AS BLOQUE, " + CRLF
	cQuery += "SUBSTR(CASE " + CRLF
	cQuery += "WHEN TRIM(P55.P55_OPERAC) = '4' AND P56.R_E_C_N_O_ IS NOT NULL AND TRIM(P56.P56_PO_NUM) IS NOT NULL THEN TRIM(P56.P56_PO_NUM) " + CRLF
	cQuery += "WHEN SW2.R_E_C_N_O_ IS NOT NULL AND TRIM(SW2.W2_PO_NUM) IS NOT NULL THEN TRIM(SW2.W2_PO_NUM) " + CRLF
	cQuery += "WHEN SWB.R_E_C_N_O_ IS NOT NULL AND TRIM(SWB.WB_NUMPO) IS NOT NULL THEN TRIM(SWB.WB_NUMPO) " + CRLF
	cQuery += "WHEN SWA.R_E_C_N_O_ IS NOT NULL AND SUBSTR(SWA.WA_PO_DI, 1, 1) = 'F' THEN " + CRLF
	cQuery += "CASE WHEN TRIM(P55.P55_WAHAWB) IS NOT NULL THEN TRIM(P55.P55_WAHAWB) ELSE NVL(TRIM(SWA.WA_HAWB), ' ') END " + CRLF
	cQuery += "ELSE ' ' END, 1, 30) AS POPI, " + CRLF
	cQuery += "SUBSTR(CASE " + CRLF
	cQuery += "WHEN TRIM(P55.P55_W6HAWB) IS NOT NULL THEN TRIM(P55.P55_W6HAWB) " + CRLF
	cQuery += "WHEN TRIM(P55.P55_OPERAC) = '4' AND TRIM(P55.P55_WAHAWB) IS NOT NULL THEN TRIM(P55.P55_WAHAWB) " + CRLF
	cQuery += "WHEN SW6.R_E_C_N_O_ IS NOT NULL THEN NVL(TRIM(SW6.W6_HAWB), ' ') " + CRLF
	cQuery += "ELSE ' ' END, 1, 30) AS EMBARQ, " + CRLF
	cQuery += "SUBSTR(NVL(TRIM(CASE " + CRLF
	cQuery += "WHEN TRIM(P55.P55_OPERAC) = '4' THEN SWBR.WB_INVOICE " + CRLF
	cQuery += "WHEN P55.P55_RECWB = 0 AND TRIM(P55.P55_TIPSE2) = 'INV' THEN NVL(" + cInvD + ", SW9.W9_INVOICE) " + CRLF
	cQuery += "ELSE SWB.WB_INVOICE END), ' '), 1, 30) AS INVOIC, " + CRLF
	cQuery += "SUBSTR(P55.P55_NUMSE2, 1, 9) AS NUMERO, " + CRLF
	cQuery += "SUBSTR(CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN NVL(TRIM(SE2.E2_PREFIXO), ' ') WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN NVL(TRIM(SE1.E1_PREFIXO), ' ') ELSE ' ' END, 1, 3) AS PREFIX, " + CRLF
	cQuery += "SUBSTR(CASE WHEN TRIM(P55.P55_OPERAC) = '4' AND SE1.R_E_C_N_O_ IS NOT NULL THEN SE1.E1_PARCELA ELSE P55.P55_WBPARC END, 1, 2) AS PARCEL, " + CRLF
	cQuery += "SUBSTR(P55.P55_TIPSE2, 1, 3) AS TIPO, " + CRLF
	cQuery += cEmi + " AS EMISSA, " + CRLF
	cQuery += cVen + " AS VENCTO, " + CRLF
	cQuery += "P55.R_E_C_N_O_ AS RECP55, " + CRLF
	cQuery += "P55.P55_RECWB AS RECWB, " + CRLF
	cQuery += "P55.P55_RECE2 AS RECE2, " + CRLF
	cQuery += "P55.P55_RECSE2 AS RECSE2, " + CRLF
	cQuery += "SUBSTR(CASE WHEN TRIM(P55.P55_FILORI) IS NOT NULL THEN P55.P55_FILORI ELSE P55.P55_FILIAL END, 1, 10) AS FILORI, " + CRLF
	cQuery += "SUBSTR(P55.P55_FORN, 1, 6) AS FORN, " + CRLF
	cQuery += "SUBSTR(P55.P55_LOJA, 1, 2) AS LOJA, " + CRLF
	// 10/11/2026: a operacao 4 (a receber da P56) vale para o Repatriamento e para o EIC09; a origem vem do P55_DSCOPE
	cQuery += "SUBSTR(CASE WHEN TRIM(P55.P55_OPERAC) = '3' THEN 'Carta de Credito' WHEN TRIM(P55.P55_OPERAC) = '4' THEN 'A Receber - ' || NVL(TRIM(P55.P55_DSCOPE), 'Repatriamento') ELSE 'A Pagar' END, 1, 30) AS ORIGEM, " + CRLF
	// coluna Vinculacoes (retorno CAOA 09/11/2026): "L/C: <numero>/<revisao>" ou "FINIMP: <contrato>"
	cQuery += "SUBSTR(NVL(" + F21606Vin() + ", ' '), 1, 40) AS CARTA, " + CRLF
	cQuery += "SUBSTR(P55.P55_OPERAC, 1, 2) AS OPERAC, " + CRLF
	cQuery += "P55.P55_RECE1 AS RECE1, " + CRLF
	cQuery += F21606Sts() + ", " + CRLF
	// retorno CAOA 09/11/2026: fornecedor (a pagar) ou cliente (a receber), moeda, valor e vinculo da parcela
	cQuery += "SUBSTR(CASE WHEN TRIM(P55.P55_OPERAC) = '4' AND SE1.R_E_C_N_O_ IS NOT NULL THEN SE1.E1_CLIENTE " + CRLF
	cQuery += "WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN SE2.E2_FORNECE ELSE P55.P55_FORN END, 1, 8) AS CODCF, " + CRLF
	cQuery += "SUBSTR(CASE WHEN TRIM(P55.P55_OPERAC) = '4' AND SE1.R_E_C_N_O_ IS NOT NULL THEN SE1.E1_LOJA " + CRLF
	cQuery += "WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN SE2.E2_LOJA ELSE P55.P55_LOJA END, 1, 4) AS LOJCF, " + CRLF
	cQuery += "SUBSTR(NVL(TRIM(CASE WHEN TRIM(P55.P55_OPERAC) = '4' THEN SA1.A1_NOME ELSE SA2.A2_NOME END), ' '), 1, 40) AS NOMCF, " + CRLF
	cQuery += "SUBSTR(NVL(TRIM(CASE " + CRLF
	cQuery += "WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN (SELECT MIN(SYF.YF_MOEDA) FROM " + RetSqlName("SYF") + " SYF WHERE SYF.YF_FILIAL = '" + cFilYF + "' AND SYF.YF_MOEFAT = SE2.E2_MOEDA AND SYF.D_E_L_E_T_ = ' ') " + CRLF
	cQuery += "WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN (SELECT MIN(SYF.YF_MOEDA) FROM " + RetSqlName("SYF") + " SYF WHERE SYF.YF_FILIAL = '" + cFilYF + "' AND SYF.YF_MOEFAT = SE1.E1_MOEDA AND SYF.D_E_L_E_T_ = ' ') " + CRLF
	cQuery += "WHEN SWB.R_E_C_N_O_ IS NOT NULL THEN SWB.WB_MOEDA END), ' '), 1, 5) AS MOEDA, " + CRLF
	cQuery += "NVL(CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN SE2.E2_VALOR WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN SE1.E1_VALOR " + CRLF
	cQuery += "WHEN SWB.R_E_C_N_O_ IS NOT NULL THEN SWB.WB_FOBMOE ELSE 0 END, 0) AS VALOR, " + CRLF
	cQuery += F21606Vc() + " AS VINC, " + CRLF
	// chamado 001050: filial do registro, titulo da linha (o total nao soma o mesmo titulo duas vezes) e classificacao financeira
	cQuery += "P55.P55_FILIAL AS FILIAL, " + CRLF
	cQuery += "CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN 'E' || SE2.R_E_C_N_O_ WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN 'R' || SE1.R_E_C_N_O_ " + CRLF
	cQuery += "WHEN SWB.R_E_C_N_O_ IS NOT NULL THEN 'W' || SWB.R_E_C_N_O_ ELSE 'P' || P55.R_E_C_N_O_ END AS TITKEY, " + CRLF
	cQuery += IIf(F21606Cls(), "SUBSTR(P55.P55_CLSFIN, 1, 30)", "' '") + " AS CLSFIN, " + CRLF
	// chamado 001050: Referencia (a receber de qualquer tipo), Claim Number (Claim), NF e Serie do Reembolso (Reembolso), da P56 do titulo
	cQuery += F21606CpP("REFER") + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " P55 " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SWB") + " SWB ON SWB.R_E_C_N_O_ = P55.P55_RECWB AND SWB.D_E_L_E_T_ = ' ' AND P55.P55_RECWB > 0 " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SE2") + " SE2 ON SE2.R_E_C_N_O_ = " + CRLF
	cQuery += F21606E2R() + " " + CRLF
	cQuery += "AND SE2.D_E_L_E_T_ = ' ' AND (P55.P55_RECE2 > 0 OR P55.P55_RECSE2 > 0) " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SW6") + " SW6 ON SW6.R_E_C_N_O_ = P55.P55_RECW6 AND SW6.D_E_L_E_T_ = ' ' AND P55.P55_RECW6 > 0 " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SWA") + " SWA ON SWA.R_E_C_N_O_ = P55.P55_RECWA AND SWA.D_E_L_E_T_ = ' ' AND P55.P55_RECWA > 0 " + CRLF
	If nTam > 0
		cQuery += "LEFT JOIN ( " + CRLF
		cQuery += "SELECT TRIM(SW2X.W2_PO_NUM) AS W2_PO_NUM, MIN(SW2X.R_E_C_N_O_) AS R_E_C_N_O_ " + CRLF
		cQuery += "FROM " + RetSqlName("SW2") + " SW2X " + CRLF
		cQuery += "WHERE SW2X.D_E_L_E_T_ = ' ' " + CRLF
		cQuery += "AND SW2X.W2_FILIAL = '" + cFilW2 + "' " + CRLF
		cQuery += "AND TRIM(SW2X.W2_PO_NUM) IS NOT NULL " + CRLF
		cQuery += "GROUP BY TRIM(SW2X.W2_PO_NUM) " + CRLF
		cQuery += ") SW2 ON SW2.W2_PO_NUM = SUBSTR(TRIM(P55.P55_WAHAWB), 1, " + cValToChar(nTam) + ") " + CRLF
		cQuery += "AND TRIM(P55.P55_WAHAWB) IS NOT NULL " + CRLF
	Else
		cQuery += "LEFT JOIN ( " + CRLF
		cQuery += "SELECT TRIM(SW2X.W2_PO_NUM) AS W2_PO_NUM, MIN(SW2X.R_E_C_N_O_) AS R_E_C_N_O_ " + CRLF
		cQuery += "FROM " + RetSqlName("SW2") + " SW2X " + CRLF
		cQuery += "WHERE 1 = 0 " + CRLF
		cQuery += "GROUP BY TRIM(SW2X.W2_PO_NUM) " + CRLF
		cQuery += ") SW2 ON 1 = 0 " + CRLF
	EndIf
	cQuery += "LEFT JOIN " + RetSqlName("SE1") + " SE1 ON SE1.R_E_C_N_O_ = P55.P55_RECE1 AND SE1.D_E_L_E_T_ = ' ' AND P55.P55_RECE1 > 0 " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("P56") + " P56 ON P56.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P56.P56_FILIAL = '" + cFilP56 + "' " + CRLF
	cQuery += "AND P56.P56_E1PREF = SE1.E1_PREFIXO " + CRLF
	cQuery += "AND P56.P56_E1NUM = SE1.E1_NUM " + CRLF
	cQuery += "AND P56.P56_E1PARC = SE1.E1_PARCELA " + CRLF
	cQuery += "AND P56.P56_E1TIPO = SE1.E1_TIPO " + CRLF
	cQuery += "AND SE1.R_E_C_N_O_ IS NOT NULL " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SWB") + " SWBR ON SWBR.R_E_C_N_O_ = P55.P55_RECWBA AND SWBR.D_E_L_E_T_ = ' ' AND P55.P55_RECWBA > 0 " + CRLF
	
	cQuery += "LEFT JOIN " + RetSqlName("SW9") + " SW9 ON SW9.W9_HAWB = SW6.W6_HAWB AND SW9.D_E_L_E_T_ = ' '  AND SW9.W9_FILIAL = SW6.W6_FILIAL AND SW9.W9_NUM = P55.P55_NUMSE2 " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SA2") + " SA2 ON SA2.D_E_L_E_T_ = ' ' AND SA2.A2_FILIAL = '" + cFilA2 + "' " + CRLF
	cQuery += "AND SA2.A2_COD = CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN SE2.E2_FORNECE ELSE P55.P55_FORN END " + CRLF
	cQuery += "AND SA2.A2_LOJA = CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN SE2.E2_LOJA ELSE P55.P55_LOJA END " + CRLF
	cQuery += "AND NVL(TRIM(P55.P55_OPERAC), ' ') <> '4' " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SA1") + " SA1 ON SA1.D_E_L_E_T_ = ' ' AND SA1.A1_FILIAL = '" + cFilA1 + "' " + CRLF
	cQuery += "AND SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SE1.R_E_C_N_O_ IS NOT NULL " + CRLF

	cQuery += "WHERE P55.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55.P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55.P55_ATIVO = 'S' " + CRLF
	// retorno CAOA 09/11/2026: titulo (ou parcela sem titulo) excluido nao aparece mais no monitor
	cQuery += "AND NOT ((P55.P55_RECE2 > 0 OR P55.P55_RECSE2 > 0) AND SE2.R_E_C_N_O_ IS NULL) " + CRLF
	cQuery += "AND NOT (P55.P55_RECWB > 0 AND SWB.R_E_C_N_O_ IS NULL AND P55.P55_RECE2 = 0 AND P55.P55_RECSE2 = 0) " + CRLF
	// 10/11/2026: titulo a receber (Repatriamento, EIC09) excluido tambem sai do monitor
	cQuery += "AND NOT (P55.P55_RECE1 > 0 AND SE1.R_E_C_N_O_ IS NULL AND P55.P55_RECWB = 0 AND P55.P55_RECE2 = 0 AND P55.P55_RECSE2 = 0) " + CRLF
	// retorno CAOA 13/11/2026: Invoice associada a PA uma vez so (F21606Ass)
	cQuery += F21606Ass()

	// retorno CAOA 10/11/2026: liquidados/baixados so se pedido (mesma regra da coluna Posicao); a pagar x a receber pela operacao
	If Len(aFilt) >= 13
		If !aFilt[11]
			cQuery += "AND NOT ((SE2.R_E_C_N_O_ IS NOT NULL AND SE2.E2_SALDO <= 0) OR (" + F21606PaL() + ") OR (SE2.R_E_C_N_O_ IS NULL AND SE1.R_E_C_N_O_ IS NOT NULL AND SE1.E1_SALDO <= 0)) " + CRLF
		EndIf
		If !aFilt[12]
			cQuery += "AND NVL(TRIM(P55.P55_OPERAC), ' ') = '4' " + CRLF
		EndIf
		If !aFilt[13]
			cQuery += "AND NVL(TRIM(P55.P55_OPERAC), ' ') <> '4' " + CRLF
		EndIf
	EndIf

	// chamado 001050: tipo de processo, Referencia, Claim Number e NF Reembolso filtram so o a receber (operacao 4)
	If Len(aFilt) >= 21 .And. aFilt[13] .And. (aFilt[15] .Or. aFilt[16] .Or. aFilt[17] .Or. aFilt[18])
		cAte := IIf(aFilt[15], " OR " + F21606Tip("CLAIM"), "") + IIf(aFilt[16], " OR " + F21606Tip("GARANTIA"), "")
		cAte += IIf(aFilt[17], " OR " + F21606Tip("REEMBOLSO"), "") + IIf(aFilt[18], " OR " + F21606Tip("REPATRIAMENTO"), "")
		cQuery += "AND (NVL(TRIM(P55.P55_OPERAC), ' ') <> '4'" + cAte + ") " + CRLF
		If !Empty(aFilt[19])
			// Claim, Garantia e Reembolso: P56_REFERE; a referencia do titulo (a unica do Repatriamento): P56_E1XREF
			cAte := "UPPER(P56.P56_E1XREF) LIKE " + F21606Lke(aFilt[19])
			If F21606Cpo("P56_REFERE")
				cAte += " OR UPPER(P56.P56_REFERE) LIKE " + F21606Lke(aFilt[19])
			EndIf
			cQuery += "AND (NVL(TRIM(P55.P55_OPERAC), ' ') <> '4' OR " + cAte + ") " + CRLF
		EndIf
		If aFilt[15] .And. !Empty(aFilt[20])
			cAte := IIf(F21606Cpo("P56_NRCLAI"), "UPPER(P56.P56_NRCLAI) LIKE " + F21606Lke(aFilt[20]), "1 = 0")
			cQuery += "AND (NVL(TRIM(P55.P55_OPERAC), ' ') <> '4' OR NOT " + F21606Tip("CLAIM") + " OR " + cAte + ") " + CRLF
		EndIf
		If aFilt[17] .And. !Empty(aFilt[21])
			cAte := IIf(F21606Cpo("P56_REEMBO"), "UPPER(P56.P56_REEMBO) LIKE " + F21606Lke(aFilt[21]), "1 = 0")
			cQuery += "AND (NVL(TRIM(P55.P55_OPERAC), ' ') <> '4' OR NOT " + F21606Tip("REEMBOLSO") + " OR " + cAte + ") " + CRLF
		EndIf
	EndIf

	If Len(aFilt) >= 10
		If !Empty(aFilt[4]) .Or. !Empty(aFilt[5])
			cQuery += "AND TRIM(" + cEmi + ") IS NOT NULL " + CRLF
		EndIf
		If !Empty(aFilt[4])
			cQuery += "AND (" + cEmi + ") >= '" + DToS(aFilt[4]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[5])
			cQuery += "AND (" + cEmi + ") <= '" + DToS(aFilt[5]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[6]) .Or. !Empty(aFilt[7])
			cQuery += "AND TRIM(" + cVen + ") IS NOT NULL " + CRLF
		EndIf
		If !Empty(aFilt[6])
			cQuery += "AND (" + cVen + ") >= '" + DToS(aFilt[6]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[7])
			cQuery += "AND (" + cVen + ") <= '" + DToS(aFilt[7]) + "' " + CRLF
		EndIf
		cAlvo := F21606In(aFilt[8])
		If !Empty(cAlvo)
			cQuery += "AND ( " + CRLF
			cQuery += "UPPER(TRIM(SWB.WB_NUMPO)) IN " + cAlvo + " " + CRLF
			cQuery += "OR UPPER(TRIM(SW2.W2_PO_NUM)) IN " + cAlvo + " " + CRLF
			cQuery += "OR (SUBSTR(SWA.WA_PO_DI, 1, 1) = 'F' AND UPPER(TRIM(P55.P55_WAHAWB)) IN " + cAlvo + ") " + CRLF
			cQuery += "OR UPPER(TRIM(P56.P56_PO_NUM)) IN " + cAlvo + " " + CRLF
			cQuery += ") " + CRLF
		EndIf
		cEmb := F21606In(aFilt[9])
		If !Empty(cEmb)
			cQuery += "AND UPPER(TRIM(CASE WHEN TRIM(P55.P55_W6HAWB) IS NOT NULL THEN P55.P55_W6HAWB " + CRLF
			cQuery += "WHEN TRIM(P55.P55_OPERAC) = '4' AND TRIM(P55.P55_WAHAWB) IS NOT NULL THEN P55.P55_WAHAWB " + CRLF
			cQuery += "WHEN SW6.R_E_C_N_O_ IS NOT NULL THEN SW6.W6_HAWB ELSE ' ' END)) IN " + cEmb + " " + CRLF
		EndIf
		cInv := F21606In(aFilt[10])
		If !Empty(cInv)
			cQuery += "AND (UPPER(TRIM(SWB.WB_INVOICE)) IN " + cInv + " " + CRLF
			cQuery += "OR UPPER(TRIM(SWBR.WB_INVOICE)) IN " + cInv + " " + CRLF
			cQuery += "OR (P55.P55_RECWB = 0 AND TRIM(P55.P55_TIPSE2) = 'INV' AND UPPER(" + cInvD + ") IN " + cInv + ")) " + CRLF
		EndIf
	EndIf

Return cQuery

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Tip
Condicao SQL do tipo de processo do a receber (chamado 001050), pelo mesmo
P55_DSCOPE que da a coluna Origem.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param cTipo, character, CLAIM, GARANTIA, REEMBOLSO ou REPATRIAMENTO
@return character, condicao SQL
/*/
//-------------------------------------------------------------------
Static Function F21606Tip(cTipo)
Return "(UPPER(NVL(TRIM(P55.P55_DSCOPE), 'REPATRIAMENTO')) LIKE '" + cTipo + "%')"

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Lke
Texto digitado no filtro para o LIKE (parte do texto).

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param cTxt, character, texto em maiusculas
@return character, texto entre % e apostrofos
/*/
//-------------------------------------------------------------------
Static Function F21606Lke(cTxt)
Return "'%" + StrTran(AllTrim(cTxt), "'", "''") + "%'"

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606CpP
Colunas da P56 do a receber (chamado 001050): REFER, NRCLAI, NFREEM e
SERREE, as quatro separadas por virgula e prontas para o SELECT. A
Referencia e a do EIC09 (P56_REFERE) ou, sem ela, a do titulo (P56_E1XREF);
Claim Number so no Claim (P56_NRCLAI); NF e Serie so no Reembolso
(P56_REEMBO e P56_REESER). Campo que nao existe no dicionario sai vazio.

@type static function
@author Joni
@since 09/12/2026
@version 1.0.0
@param cIni, character, nao usado (reservado)
@return character, trecho do SELECT
/*/
//-------------------------------------------------------------------
Static Function F21606CpP(cIni)
	Local cOp4 := "TRIM(P55.P55_OPERAC) = '4' AND P56.R_E_C_N_O_ IS NOT NULL"
	Local cRef := ""
	Local cTxt := ""

	// Referencia
	If F21606Cpo("P56_REFERE")
		cRef := "CASE WHEN " + cOp4 + " THEN CASE WHEN TRIM(P56.P56_REFERE) IS NOT NULL THEN TRIM(P56.P56_REFERE) ELSE TRIM(P56.P56_E1XREF) END ELSE ' ' END"
	Else
		cRef := "CASE WHEN " + cOp4 + " THEN TRIM(P56.P56_E1XREF) ELSE ' ' END"
	EndIf
	cTxt := "SUBSTR(NVL(" + cRef + ", ' '), 1, 50) AS REFER, " + CRLF
	// Claim Number
	If F21606Cpo("P56_NRCLAI")
		cTxt += "SUBSTR(NVL(CASE WHEN " + cOp4 + " AND " + F21606Tip("CLAIM") + " THEN TRIM(P56.P56_NRCLAI) ELSE ' ' END, ' '), 1, 30) AS NRCLAI, " + CRLF
	Else
		cTxt += "' ' AS NRCLAI, " + CRLF
	EndIf
	// NF Reembolso e Serie
	If F21606Cpo("P56_REEMBO")
		cTxt += "SUBSTR(NVL(CASE WHEN " + cOp4 + " AND " + F21606Tip("REEMBOLSO") + " THEN TRIM(P56.P56_REEMBO) ELSE ' ' END, ' '), 1, 20) AS NFREEM, " + CRLF
	Else
		cTxt += "' ' AS NFREEM, " + CRLF
	EndIf
	If F21606Cpo("P56_REESER")
		cTxt += "SUBSTR(NVL(CASE WHEN " + cOp4 + " AND " + F21606Tip("REEMBOLSO") + " THEN TRIM(P56.P56_REESER) ELSE ' ' END, ' '), 1, 3) AS SERREE " + CRLF
	Else
		cTxt += "' ' AS SERREE " + CRLF
	EndIf

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Cls
Campo de classificacao financeira (P55_CLSFIN) existe na P55 (chamado 001050).

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@return logical
/*/
//-------------------------------------------------------------------
Static Function F21606Cls()
	Local aArea := GetArea()
	Local lTem := .F.

	dbSelectArea("P55")
	lTem := P55->(FieldPos("P55_CLSFIN")) > 0
	RestArea(aArea)

Return lTem

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Cla
Botao Classificar (chamado 001050): pede a classificacao financeira e grava
no P55_CLSFIN de todos os registros marcados, a pagar e a receber. Vazio
limpa a classificacao, com confirmacao. Sem o campo no dicionario, avisa.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Cla()
	Local aMarc := {}
	Local aPergs := {}
	Local aRet := {}
	Local aGrv := {}
	Local aLin := {}
	Local cCls := ""
	Local cMot := ""
	Local cSemAc := ""
	Local cIni := ""
	Local nTam := 0
	Local nIni := 0
	Local nFim := 0
	Local nOk := 0
	Local nFal := 0
	Local nI := 0

	If Select("E3MON") == 0
		Return NIL
	EndIf
	If !F21606Cls()
		MsgAlert("O campo de classificação financeira (P55_CLSFIN) ainda não existe neste ambiente." + CRLF + CRLF + ;
			"Aplique o update de dicionário do chamado 001050 para usar o Classificar.", "EIC03")
		Return NIL
	EndIf
	aMarc := F21606Mar()
	If Len(aMarc) == 0
		MsgAlert("Selecione ao menos um registro.", "EIC03")
		Return NIL
	EndIf
	cSemAc := F21606Acs(aMarc)
	If !Empty(cSemAc)
		MsgAlert("Você não tem acesso a esta(s) filial(is) dos registros selecionados:" + CRLF + CRLF + cSemAc + CRLF + "Nada foi gravado.", "EIC03")
		Return NIL
	EndIf

	// todos os marcados com a mesma classificacao: ela ja vem preenchida
	nTam := Len(P55->P55_CLSFIN)
	cCls := aMarc[1][23]
	For nI := 2 To Len(aMarc)
		If !(AllTrim(aMarc[nI][23]) == AllTrim(cCls))
			cCls := ""
			Exit
		EndIf
	Next nI
	aAdd(aPergs, {1, "Classifica", PadR(cCls, nTam), "", ".T.", "", ".T.", 120, .F.})
	If !ParamBox(aPergs, "Classificar", @aRet, , , .T., 0, 0, , , .F., .F.)
		Return NIL
	EndIf
	cCls := AllTrim(cValToChar(aRet[1]))
	If Empty(cCls) .And. !MsgYesNo("Classificação em branco: limpar a classificação de " + cValToChar(Len(aMarc)) + " registro(s)?", "EIC03")
		Return NIL
	EndIf

	nIni := Seconds()
	cIni := DToC(Date()) + " " + Time()
	cMot := "Classifica: " + IIf(Empty(cCls), "(em branco)", cCls)
	For nI := 1 To Len(aMarc)
		aGrv := F21606NaF(aMarc[nI][22], {|| F21606ClG(aMarc[nI][1], cCls, cMot)})
		If aGrv[1]
			nOk := nOk + 1
			E3MON->(dbGoto(aMarc[nI][18]))
			If !E3MON->(Eof()) .And. E3MON->(RecNo()) == aMarc[nI][18]
				RecLock("E3MON", .F.)
				E3MON->OK := Space(2)
				E3MON->CLSFIN := cCls
				E3MON->(MsUnLock())
			EndIf
		Else
			nFal := nFal + 1
		EndIf
		aAdd(aLin, F21606Det(aMarc[nI], "", cMot, IIf(aGrv[1], "Sucesso", "Falha"), aGrv[2]))
	Next nI

	nFim := Seconds()
	If nFim < nIni
		nFim += 86400
	EndIf
	F21606Log(F21606Cab("Classificar", cIni, nFim - nIni, nOk, nFal, aLin))
	F21606Tot()
	dbSelectArea("E3MON")
	If ValType(oBrw) == "O"
		oBrw:Refresh()
	EndIf

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606ClG
Grava o P55_CLSFIN na linha ativa do titulo, na filial corrente (chamado
001050). A linha nao muda de operacao nem de usuario (quem bloqueou continua
na tela): a troca fica no rastro, numa linha nao ativa "Classificar". Mesmo
semaforo do U_F0121609; so grava se a linha ainda for a ativa do titulo.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param nRec, numeric, RecNo da linha ativa na P55
@param cCls, character, classificacao
@param cMot, character, texto do rastro
@return array, {logical, mensagem}
/*/
//-------------------------------------------------------------------
Static Function F21606ClG(nRec, cCls, cMot)
	Local aRet := {.F., "Falha de gravacao."}
	Local aArea := GetArea()
	Local bErro := NIL
	Local oErr := NIL
	Local cSema := ""
	Local lSema := .F.
	Local lLock := .F.
	Local nTent := 0

	dbSelectArea("P55")
	P55->(dbGoto(nRec))
	If P55->(Eof()) .Or. P55->(RecNo()) <> nRec .Or. P55->(Deleted())
		aRet[2] := "Registro de origem nao encontrado."
		RestArea(aArea)
		Return aRet
	EndIf

	cSema := "F0121609_" + AllTrim(cFilAnt) + "_" + StrTran(F21606Key(P55->P55_RECWB, P55->P55_RECE2, P55->P55_RECSE2, P55->P55_RECE1), " ", "")
	For nTent := 1 To 10
		lSema := LockByName(cSema, .T., .F.)
		If lSema
			Exit
		EndIf
		Sleep(300)
	Next nTent
	If !lSema
		aRet[2] := "Titulo em uso por outro usuario."
		RestArea(aArea)
		Return aRet
	EndIf

	bErro := ErrorBlock({|oE| Break(oE)})
	Begin Sequence
		lLock := RecLock("P55", .F.)
		If !lLock
			aRet[2] := "Titulo em uso por outro usuario."
		ElseIf !(AllTrim(P55->P55_ATIVO) == "S")
			aRet[2] := "Registro nao e mais o ativo do titulo. Use Atualizar Dados."
		Else
			P55->P55_CLSFIN := cCls
			aRet := {.T., "Registro atualizado com sucesso."}
		EndIf
		If lLock
			P55->(MsUnLock())
			lLock := .F.
		EndIf
	Recover Using oErr
		If lLock
			P55->(MsUnLock())
		EndIf
		aRet := {.F., "Falha de gravacao. " + IIf(ValType(oErr) == "O", AllTrim(oErr:Description), "")}
	End Sequence
	ErrorBlock(bErro)

	If aRet[1]
		F21606Fal(nRec, "CL", "Classificar", cMot, "", .F.)
	EndIf
	UnLockByName(cSema, .T., .F.)
	RestArea(aArea)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Sts
Colunas de situacao da grade (usuario/data/hora do bloqueio, situacao
financeira, banco do chaveamento e data da baixa). Usada na carga e na
releitura da linha, para as duas darem o mesmo resultado.
Espera os apelidos P55, SE2 e SE1 na consulta.
BLQFIN: B = bloqueio financeiro (E2_XBLOCKP preenchido ou E2_XSTAPRO P/R), 2 = liberado (a pagar),
A = a receber em aberto (E1_SALDO > 0), X = a receber baixado (E1_SALDO = 0),
1 = a receber sem titulo localizado.

@type static function
@author Joni
@since 07/11/2026
@version 1.0.0
@return character, trecho do SELECT
/*/
//-------------------------------------------------------------------
Static Function F21606Sts()
	Local cCols := ""
	Local cDtVaz := Space(8)
	Local cBlqFin := ""
	Local aTamBlq := {}

	// retorno CAOA 10/11/2026: o "B/W" nunca ocorria. Bloqueio financeiro = o titulo que os filtros de
	// pagamento da CAOA deixam de fora (F240FIL, F290BFIL, F080FILB, F090QFIL): E2_XBLOCKP preenchido
	// ou E2_XSTAPRO P (pendente) / R (reprovado)
	aTamBlq := TamSX3("E2_XBLOCKP")
	If ValType(aTamBlq) == "A" .And. Len(aTamBlq) > 0 .And. aTamBlq[1] > 0
		cBlqFin := "TRIM(SE2.E2_XBLOCKP) IS NOT NULL"
	EndIf
	If F21606Cpo("E2_XSTAPRO")
		cBlqFin += IIf(Empty(cBlqFin), "", " OR ") + "NVL(TRIM(SE2.E2_XSTAPRO), ' ') IN ('P', 'R')"
	EndIf
	If Empty(cBlqFin)
		cBlqFin := "1 = 0"
	Else
		cBlqFin := "(" + cBlqFin + ")"
	EndIf

	// usuario, data e hora de quem bloqueou ou chaveou (retorno CAOA 09/11/2026: tambem no chaveado)
	cCols := "SUBSTR(CASE WHEN TRIM(P55.P55_BLOQUE) IN ('B', 'C') THEN NVL(P55.P55_NOMUSR, ' ') ELSE ' ' END, 1, 50) AS NOMUSR, " + CRLF
	cCols += "CASE WHEN TRIM(P55.P55_BLOQUE) IN ('B', 'C') THEN NVL(P55.P55_DATA, '" + cDtVaz + "') ELSE '" + cDtVaz + "' END AS DTACAO, " + CRLF
	cCols += "SUBSTR(CASE WHEN TRIM(P55.P55_BLOQUE) IN ('B', 'C') THEN NVL(P55.P55_HORA, ' ') ELSE ' ' END, 1, 8) AS HORA, " + CRLF
	cCols += "SUBSTR(CASE " + CRLF
	cCols += "WHEN TRIM(P55.P55_OPERAC) = '4' AND SE1.R_E_C_N_O_ IS NOT NULL AND SE1.E1_SALDO <= 0 THEN 'X' " + CRLF
	cCols += "WHEN TRIM(P55.P55_OPERAC) = '4' AND SE1.R_E_C_N_O_ IS NOT NULL THEN 'A' " + CRLF
	cCols += "WHEN TRIM(P55.P55_OPERAC) = '4' THEN '1' " + CRLF
	cCols += "WHEN SE2.R_E_C_N_O_ IS NOT NULL AND " + cBlqFin + " THEN 'B' " + CRLF
	cCols += "WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN '2' " + CRLF
	cCols += "WHEN SE1.R_E_C_N_O_ IS NOT NULL AND SE1.E1_SALDO <= 0 THEN 'X' " + CRLF
	cCols += "WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN 'A' " + CRLF
	cCols += "ELSE ' ' END, 1, 1) AS BLQFIN, " + CRLF
	cCols += "SUBSTR(NVL(P55.P55_CHAVEA, ' '), 1, 30) AS CHAVEA, " + CRLF
	// Dt Baixa: titulo a pagar (E2_BAIXA, retorno CAOA 09/11/2026) ou a receber (E1_BAIXA)
	cCols += "CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL AND TRIM(SE2.E2_BAIXA) IS NOT NULL THEN SE2.E2_BAIXA " + CRLF
	cCols += "WHEN SE1.R_E_C_N_O_ IS NOT NULL AND TRIM(SE1.E1_BAIXA) IS NOT NULL THEN SE1.E1_BAIXA ELSE '" + cDtVaz + "' END AS DTBAIX, " + CRLF
	// Posicao: A = aberto, L = liquidado (saldo zero), P = baixa parcial (saldo menor que o valor; retorno CAOA 11/11/2026)
	// retorno CAOA 12/11/2026: o PA tem o saldo pela SWB (F21606PaL/F21606PaS), porque a associacao nao mexe no E2_SALDO
	cCols += "SUBSTR(CASE WHEN TRIM(P55.P55_OPERAC) = '3' THEN ' ' " + CRLF
	cCols += "WHEN SE2.R_E_C_N_O_ IS NOT NULL AND SE2.E2_SALDO <= 0 THEN 'L' " + CRLF
	cCols += "WHEN " + F21606PaL() + " THEN 'L' " + CRLF
	cCols += "WHEN " + F21606PaC() + " AND " + F21606PaS() + " > 0 THEN 'P' " + CRLF
	cCols += "WHEN SE2.R_E_C_N_O_ IS NOT NULL AND SE2.E2_SALDO < SE2.E2_VALOR THEN 'P' WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN 'A' " + CRLF
	cCols += "WHEN SE1.R_E_C_N_O_ IS NOT NULL AND SE1.E1_SALDO <= 0 THEN 'L' " + CRLF
	cCols += "WHEN SE1.R_E_C_N_O_ IS NOT NULL AND SE1.E1_SALDO < SE1.E1_VALOR THEN 'P' WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN 'A' " + CRLF
	cCols += "ELSE ' ' END, 1, 1) AS POSIC"

Return cCols

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Ref
Legenda dinamica: ao mudar de linha (setas, clique), rele no banco a
situacao do titulo da linha posicionada e, se mudou desde a carga
(acao de outro usuario, baixa, bloqueio financeiro), atualiza a linha
da E3MON e repinta a linha, trocando a cor da legenda.
Mantem a linha P55 da carga enquanto ela for a ativa; se outra acao
ja a desativou, assume a ativa mais nova do mesmo titulo (mesma chave
do U_F0121609: RECWB, senao RECE2, senao RECSE2, senao RECE1).

@type static function
@author Joni
@since 07/11/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Ref()
	Local aArea := {}
	Local cQuery := ""
	Local cAlias := ""
	Local cChave := ""
	Local nRecTmp := 0
	Local nRecP55 := 0
	Local nNovo := 0
	Local lMudou := .F.
	Local bErro := Nil

	If lRefLin .Or. Select("E3MON") == 0 .Or. E3MON->(Eof())
		Return NIL
	EndIf

	nRecTmp := E3MON->(RecNo())
	nRecP55 := E3MON->RECP55
	If E3MON->RECWB > 0
		cChave := "AND P55.P55_RECWB = " + cValToChar(E3MON->RECWB) + " "
	ElseIf E3MON->RECE2 > 0
		cChave := "AND P55.P55_RECWB = 0 AND P55.P55_RECE2 = " + cValToChar(E3MON->RECE2) + " "
	ElseIf E3MON->RECSE2 > 0
		cChave := "AND P55.P55_RECWB = 0 AND P55.P55_RECE2 = 0 AND P55.P55_RECSE2 = " + cValToChar(E3MON->RECSE2) + " "
	ElseIf E3MON->RECE1 > 0
		cChave := "AND P55.P55_RECWB = 0 AND P55.P55_RECE2 = 0 AND P55.P55_RECSE2 = 0 AND P55.P55_RECE1 = " + cValToChar(E3MON->RECE1) + " "
	ElseIf nRecP55 > 0
		cChave := "AND P55.R_E_C_N_O_ = " + cValToChar(nRecP55) + " "
	Else
		Return NIL
	EndIf
	If AllTrim(E3MON->OPERAC) == "3"
		cChave += "AND TRIM(P55.P55_OPERAC) = '3' "
	Else
		cChave += "AND TRIM(P55.P55_OPERAC) <> '3' "
	EndIf

	lRefLin := .T.
	aArea := GetArea()
	// chamado 001050: a consulta usa as filiais do registro da linha
	cQuery := F21606NaF(E3MON->FILIAL, {|| F21606RfQ(cChave, nRecP55)})

	bErro := ErrorBlock({|e| Break(e)})
	Begin Sequence
		cAlias := MPSysOpenQuery(cQuery)
		If !Empty(cAlias) .And. Select(cAlias) > 0
			If (cAlias)->(!Eof())
				nNovo := (cAlias)->RECP55
				If ValType(nNovo) == "C"
					nNovo := Val(nNovo)
				EndIf
				E3MON->(dbGoto(nRecTmp))
				If E3MON->(!Eof()) .And. E3MON->(RecNo()) == nRecTmp
					lMudou := nNovo <> E3MON->RECP55 ;
						.Or. AllTrim((cAlias)->BLOQUE) <> AllTrim(E3MON->BLOQUE) ;
						.Or. AllTrim((cAlias)->BLQFIN) <> AllTrim(E3MON->BLQFIN) ;
						.Or. AllTrim((cAlias)->CHAVEA) <> AllTrim(E3MON->CHAVEA) ;
						.Or. AllTrim((cAlias)->NOMUSR) <> AllTrim(E3MON->NOMUSR) ;
						.Or. F21606SD((cAlias)->DTACAO) <> E3MON->DTACAO ;
						.Or. AllTrim((cAlias)->HORA) <> AllTrim(E3MON->HORA) ;
						.Or. F21606SD((cAlias)->DTBAIX) <> E3MON->DTBAIX ;
						.Or. AllTrim((cAlias)->POSIC) <> AllTrim(E3MON->POSIC) ;
						.Or. AllTrim((cAlias)->CARTA) <> AllTrim(E3MON->CARTA) ;
						.Or. AllTrim((cAlias)->VINC) <> AllTrim(E3MON->VINC)
					If lMudou
						RecLock("E3MON", .F.)
						E3MON->RECP55 := nNovo
						E3MON->BLOQUE := (cAlias)->BLOQUE
						E3MON->BLQFIN := (cAlias)->BLQFIN
						E3MON->CHAVEA := (cAlias)->CHAVEA
						E3MON->NOMUSR := (cAlias)->NOMUSR
						E3MON->DTACAO := F21606SD((cAlias)->DTACAO)
						E3MON->HORA := (cAlias)->HORA
						E3MON->DTBAIX := F21606SD((cAlias)->DTBAIX)
						E3MON->POSIC := (cAlias)->POSIC
						E3MON->CARTA := (cAlias)->CARTA
						E3MON->VINC := (cAlias)->VINC
						E3MON->(MsUnLock())
					EndIf
				EndIf
			EndIf
			(cAlias)->(dbCloseArea())
		EndIf
	Recover
		lMudou := .F.
		If !Empty(cAlias) .And. Select(cAlias) > 0
			(cAlias)->(dbCloseArea())
		EndIf
	End Sequence
	ErrorBlock(bErro)

	RestArea(aArea)
	E3MON->(dbGoto(nRecTmp))
	If lMudou .And. ValType(oBrw) == "O"
		bErro := ErrorBlock({|e| Break(e)})
		Begin Sequence
			// sem parametro: LineRefresh(oBrw:nAt) repinta a linha de baixo (teste 07/11/2026)
			oBrw:LineRefresh()
		Recover
			oBrw:Refresh()
		End Sequence
		ErrorBlock(bErro)
	EndIf
	lRefLin := .F.

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606RfQ
Consulta da releitura da linha (F21606Ref), na filial corrente.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param cChave, character, condicao da chave do titulo
@param nRecP55, numeric, linha da P55 na grade
@return character, consulta
/*/
//-------------------------------------------------------------------
Static Function F21606RfQ(cChave, nRecP55)
	Local cQuery := ""
	Local cFil := ""

	cFil := StrTran(xFilial("P55"), "'", "''")

	cQuery := "SELECT P55.R_E_C_N_O_ AS RECP55, SUBSTR(P55.P55_BLOQUE, 1, 2) AS BLOQUE, " + CRLF
	cQuery += F21606Sts() + ", " + CRLF
	// 10/11/2026: vinculo da parcela tambem relido (vincular a carta com o monitor aberto muda a cor)
	cQuery += "SUBSTR(NVL(" + F21606Vin() + ", ' '), 1, 40) AS CARTA, " + CRLF
	cQuery += F21606Vc() + " AS VINC " + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " P55 " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SWB") + " SWB ON SWB.R_E_C_N_O_ = P55.P55_RECWB AND SWB.D_E_L_E_T_ = ' ' AND P55.P55_RECWB > 0 " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SE2") + " SE2 ON SE2.R_E_C_N_O_ = " + CRLF
	cQuery += F21606E2R() + " " + CRLF
	cQuery += "AND SE2.D_E_L_E_T_ = ' ' AND (P55.P55_RECE2 > 0 OR P55.P55_RECSE2 > 0) " + CRLF
	cQuery += "LEFT JOIN " + RetSqlName("SE1") + " SE1 ON SE1.R_E_C_N_O_ = P55.P55_RECE1 AND SE1.D_E_L_E_T_ = ' ' AND P55.P55_RECE1 > 0 " + CRLF
	cQuery += "WHERE P55.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55.P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55.P55_ATIVO = 'S' " + CRLF
	cQuery += cChave + CRLF
	cQuery += "ORDER BY CASE WHEN P55.R_E_C_N_O_ = " + cValToChar(nRecP55) + " THEN 0 ELSE 1 END, P55.R_E_C_N_O_ DESC"

Return cQuery

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606SD
Converte data vinda da consulta (AAAAMMDD ou data) para data.

@type static function
@author Joni
@since 07/11/2026
@version 1.0.0
@param xVal, variant, data ou caractere AAAAMMDD
@return date
/*/
//-------------------------------------------------------------------
Static Function F21606SD(xVal)
	Local dRet := CToD("")

	If ValType(xVal) == "D"
		dRet := xVal
	ElseIf ValType(xVal) == "C" .And. !Empty(xVal)
		dRet := SToD(AllTrim(xVal))
	EndIf

Return dRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Ins
Grava o SELECT na temporaria E3MON pelo nome real.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.1.0
@param cQuery, character, SELECT da grade
@param aFilt, array, filtros; posicoes 1 a 3 sao PO/PI, Embarque e Invoice
@return logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F21606Ins(cQuery, aFilt)
	Local cInsert := ""
	Local cCampos := ""
	Local cSelect := ""
	Local cWhere := ""
	Local nSQLError := 0
	Local nMarc := 0
	Local lPo := .F.
	Local lEmb := .F.
	Local lInv := .F.

	Default cQuery := ""
	Default aFilt := {}

	If Empty(cQuery) .Or. ValType(oTmp) <> "O"
		Return .F.
	EndIf

	cCampos := "OK, BLOQUE, POPI, EMBARQ, INVOIC, NUMERO, PREFIX, PARCEL, TIPO, EMISSA, VENCTO, RECP55, RECWB, RECE2, RECSE2, FILORI, FORN, LOJA, ORIGEM, CARTA, OPERAC, RECE1, NOMUSR, DTACAO, HORA, BLQFIN, CHAVEA, DTBAIX, "
	cCampos += "POSIC, CODCF, LOJCF, NOMCF, MOEDA, VALOR, VINC, FILIAL, TITKEY, CLSFIN, REFER, NRCLAI, NFREEM, SERREE"
	cSelect := "SRC.OK, SRC.BLOQUE, SRC.POPI, SRC.EMBARQ, SRC.INVOIC, SRC.NUMERO, SRC.PREFIX, SRC.PARCEL, SRC.TIPO, SRC.EMISSA, SRC.VENCTO, SRC.RECP55, SRC.RECWB, SRC.RECE2, SRC.RECSE2, SRC.FILORI, SRC.FORN, SRC.LOJA, SRC.ORIGEM, SRC.CARTA, SRC.OPERAC, SRC.RECE1, SRC.NOMUSR, SRC.DTACAO, SRC.HORA, SRC.BLQFIN, SRC.CHAVEA, SRC.DTBAIX, "
	cSelect += "SRC.POSIC, SRC.CODCF, SRC.LOJCF, SRC.NOMCF, SRC.MOEDA, SRC.VALOR, SRC.VINC, SRC.FILIAL, SRC.TITKEY, SRC.CLSFIN, SRC.REFER, SRC.NRCLAI, SRC.NFREEM, SRC.SERREE"

	cInsert := "INSERT INTO " + oTmp:GetRealName() + " (" + cCampos + ") " + CRLF
	cInsert += "SELECT " + cSelect + " " + CRLF
	cInsert += "FROM (" + cQuery + ") SRC " + CRLF
	If Len(aFilt) < 3
		nMarc := 3
	Else
		lPo := RetValLog(aFilt[1])
		lEmb := RetValLog(aFilt[2])
		lInv := RetValLog(aFilt[3])
		If lPo
			cWhere := "TRIM(SRC.POPI) IS NOT NULL"
			nMarc := nMarc + 1
		EndIf
		If lEmb
			If !Empty(cWhere)
				cWhere += " OR "
			EndIf
			cWhere += "TRIM(SRC.EMBARQ) IS NOT NULL"
			nMarc := nMarc + 1
		EndIf
		If lInv
			If !Empty(cWhere)
				cWhere += " OR "
			EndIf
			cWhere += "TRIM(SRC.INVOIC) IS NOT NULL"
			nMarc := nMarc + 1
		EndIf
	EndIf
	If nMarc == 0
		cInsert += "WHERE 1 = 0 " + CRLF
	ElseIf nMarc < 3
		cInsert += "WHERE (" + cWhere + ") " + CRLF
	EndIf
	//ordena pelo RECWB, RECE2 ou RECSE2, e pelo RECP55
	//ordena pelo embarque e pelo recno da P55
	//chamado 001050: a filial vem primeiro (a carga e feita uma filial por vez, em ordem)
	cInsert += "ORDER BY SRC.FILIAL, SRC.POPI, " + CRLF
	cInsert += "SRC.EMBARQ, " + CRLF
	cInsert += "SRC.INVOIC, " + CRLF
	cInsert += "SRC.RECP55"	
	//Alert(cInsert)
	nSQLError := TCSQLExec(cInsert)
	If nSQLError < 0
		MsgStop(TCSQLError(), "F0121606 - Erro INSERT TMP")
		Return .F.
	EndIf

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Mar
Copia as linhas marcadas da E3MON. A posicao 18 guarda o recno da grade
a 22 a filial do registro (P55_FILIAL) e a 23 a classificacao financeira.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.1.0
@return array, linhas marcadas
/*/
//-------------------------------------------------------------------
Static Function F21606Mar()
	Local aMarc := {}
	Local aArea := GetArea()

	dbSelectArea("E3MON")
	dbGoTop()
	While !Eof()
		If AllTrim(E3MON->OK) == AllTrim(cMarcaMon) .And. !Empty(cMarcaMon)
			aAdd(aMarc, { ;
				E3MON->RECP55, AllTrim(E3MON->BLOQUE), E3MON->RECWB, ;
				E3MON->RECE2, E3MON->RECSE2, E3MON->FILORI, E3MON->NUMERO, ;
				E3MON->PREFIX, E3MON->PARCEL, E3MON->TIPO, E3MON->FORN, ;
				E3MON->LOJA, E3MON->POPI, E3MON->EMBARQ, E3MON->INVOIC, ;
				E3MON->EMISSA, E3MON->VENCTO, E3MON->(RecNo()), ;
				E3MON->OPERAC, E3MON->RECE1, AllTrim(E3MON->CHAVEA), E3MON->FILIAL, E3MON->CLSFIN })
		EndIf
		dbSkip()
	EndDo
	RestArea(aArea)

Return aMarc

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Igu
Indica se todas as linhas marcadas tem o mesmo P55_BLOQUE.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return logical
/*/
//-------------------------------------------------------------------
Static Function F21606Igu(aMarc, cEst)
	Local lOk := .T.
	Local nI := 0

	For nI := 1 To Len(aMarc)
		If aMarc[nI][2] <> cEst
			lOk := .F.
		EndIf
	Next nI

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Dup
Indica se a marcacao repete a chave do titulo.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return logical, .T. se ha duplicidade
/*/
//-------------------------------------------------------------------
Static Function F21606Dup(aMarc)
	Local lDup := .F.
	Local aChv := {}
	Local nI := 0
	Local cKey := ""

	For nI := 1 To Len(aMarc)
		cKey := F21606Key(aMarc[nI][3], aMarc[nI][4], aMarc[nI][5], aMarc[nI][20])
		If aScan(aChv, {|x| x == cKey}) > 0
			lDup := .T.
		Else
			aAdd(aChv, cKey)
		EndIf
	Next nI

Return lDup

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Key
Chave do titulo: RECWB, senao RECE2, senao RECSE2, senao RECE1.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606Key(nWb, nE2, nS2, nE1)
	Local cKey := ""

	Default nE1 := 0

	If nWb > 0
		cKey := "W" + Str(nWb, 10)
	ElseIf nE2 > 0
		cKey := "E" + Str(nE2, 10)
	ElseIf nS2 > 0
		cKey := "S" + Str(nS2, 10)
	ElseIf nE1 > 0
		cKey := "R" + Str(nE1, 10)
	Else
		cKey := "S" + Str(nS2, 10)
	EndIf

Return cKey

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Rep
Indica se a marcacao tem titulo a receber de repatriamento.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@param aMarc, array, linhas marcadas
@return logical, .T. se alguma linha e operacao 4
/*/
//-------------------------------------------------------------------
Static Function F21606Rep(aMarc)
	Local lRep := .F.
	Local nI := 0

	For nI := 1 To Len(aMarc)
		If AllTrim(cValToChar(aMarc[nI][19])) == "4"
			lRep := .T.
			Exit
		EndIf
	Next nI

Return lRep

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Crt
Indica se a marcacao tem rastro de carta de credito.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@param aMarc, array, linhas marcadas
@return logical, .T. se alguma linha e operacao 3
/*/
//-------------------------------------------------------------------
Static Function F21606Crt(aMarc)
	Local lCarta := .F.
	Local nI := 0

	For nI := 1 To Len(aMarc)
		If AllTrim(cValToChar(aMarc[nI][19])) == "3"
			lCarta := .T.
			Exit
		EndIf
	Next nI

Return lCarta

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Mat
Matriz de bloqueio, desbloqueio e chaveamento.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return logical, .T. se a acao grava linha
/*/
//-------------------------------------------------------------------
Static Function F21606Mat(cAcao, cEst, cNome, cPar, cNovo, lPede, lObr)
	Local lOk := .F.

	cNome := ""
	cPar := ""
	cNovo := ""
	lPede := .F.
	lObr := .F.

	Do Case
		Case cAcao == "BL" .And. Empty(cEst)
			lOk := .T.
			cNome := "Bloquear"
			cPar := "FS_C012163"
			cNovo := "B"
		Case cAcao == "DB" .And. cEst == "B"
			lOk := .T.
			cNome := "Desbloquear"
			cPar := "FS_C012164"
			cNovo := ""
		Case cAcao == "CH" .And. Empty(cEst)
			lOk := .T.
			cNome := "Chavear"
			cPar := "FS_C012165"
			cNovo := "C"
			lPede := .T.
			lObr := .T.
		Case cAcao == "CH" .And. cEst == "C"
			lOk := .T.
			cNome := "Deschavear"
			cPar := "FS_C012165"
			cNovo := ""
			lPede := .T.
			lObr := .F.
	EndCase

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Perm
Usuario logado esta na lista do parametro (codigos de usuario separados
por | ; ou virgula, espacos ignorados). Parametro vazio ou inexistente:
todos podem (08/11/2026; chamado 001011: FS_C012171, separador |).

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.1.0
@param cPar, character, nome SX6
@return logical
@history 25/11/2026; Joni; Chamado 001011: separador | (exemplo da CAOA: 002731|001234), alem de ; e virgula
/*/
//-------------------------------------------------------------------
Static Function F21606Perm(cPar)
	Local lTem := .F.
	Local cLista := ""
	Local cUsr := ""
	Local aItens := {}
	Local nI := 0

	cLista := AllTrim(cValToChar(SuperGetMV(cPar, .F., "")))
	If Empty(cLista)
		Return .T.
	EndIf
	cUsr := AllTrim(RetCodUsr())
	If Empty(cUsr)
		Return .F.
	EndIf

	cLista := StrTran(cLista, ";", "|")
	cLista := StrTran(cLista, ",", "|")
	aItens := StrTokArr(cLista, "|")
	For nI := 1 To Len(aItens)
		If AllTrim(aItens[nI]) == cUsr
			lTem := .T.
			Exit
		EndIf
	Next nI

Return lTem

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606NPm
Aviso de usuario sem permissao (chamado 001011): diz quem e o usuario,
qual acao foi recusada e qual parametro libera (MsgAlert, como os
demais avisos do monitor).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cAcao, character, BL, DB ou CH
@param cPar, character, parametro que recusou
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606NPm(cAcao, cPar)
	Local cUsr := AllTrim(RetCodUsr())
	Local cNomAc := ""

	Do Case
		Case cAcao == "BL"
			cNomAc := "Bloquear"
		Case cAcao == "DB"
			cNomAc := "Desbloquear"
		Otherwise
			cNomAc := "Des/Chavear"
	EndCase

	MsgAlert("O usuário " + cUsr + " - " + AllTrim(UsrRetName(cUsr)) + " não tem permissão para " + cNomAc + ;
		" no Monitor Financeiro Import." + CRLF + CRLF + ;
		"As ações Bloquear, Desbloquear e Des/Chavear estão liberadas somente para os usuários do parâmetro " + ;
		cPar + ". Peça a inclusão do seu código de usuário ao administrador do sistema.", "EIC03 - Sem permissão")

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Dig
Pede motivo e, no chaveamento, o banco.
No deschaveamento pede somente o motivo.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return logical, .T. se o usuario confirmou dados validos
/*/
//-------------------------------------------------------------------
Static Function F21606Dig(lPede, lObr, cBco, cMot)
	Local aPergs := {}
	Local aRet := {}
	Local lOk := .F.
	Local cAtual := ""

	cAtual := PadR(AllTrim(cValToChar(cBco)), 3)
	cBco := ""
	cMot := ""
	If lPede
		aAdd(aPergs, {1, IIf(lObr, "Banco", "Banco (vazio tira o chaveamento)"), cAtual, "@!", ".T.", "SA6", ".T.", 3, lObr})
	EndIf
	
	aAdd(aPergs,{11,"Informe o motivo","",".T.",".T.",.T.})
	If !ParamBox(aPergs, "Motivo", @aRet, , , .T., 0, 0, , , .F., .F.)
		Return .F.
	EndIf
	If lPede
		If Len(aRet) >= 1
			cBco := Upper(AllTrim(cValToChar(aRet[1])))
		EndIf
		If Len(aRet) >= 2
			cMot := AllTrim(cValToChar(aRet[2]))
		EndIf
	ElseIf Len(aRet) >= 1
		cMot := AllTrim(cValToChar(aRet[1]))
	EndIf

	If Empty(cMot)
		MsgAlert("Informe o motivo.", "EIC03")
		Return .F.
	EndIf
	If lObr .And. Empty(cBco)
		MsgAlert("Informe o banco.", "EIC03")
		Return .F.
	EndIf
	// o cadastro do banco e conferido na filial de cada registro (F21606BcF, chamado 001050)
	lOk := .T.

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Bco
Banco existe na SA6 da filial.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@param cBco, character, codigo
@param cFilReg, character, filial do registro
@return logical
/*/
//-------------------------------------------------------------------
Static Function F21606Bco(cBco, cFilReg)
	Local lAchei := .F.
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cCod := ""

	cFil := StrTran(xFilial("SA6", cFilReg), "'", "''")
	cCod := StrTran(PadR(AllTrim(cBco), 3), "'", "''")
	cQuery := "SELECT A6_COD " + CRLF
	cQuery += "FROM " + RetSqlName("SA6") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND A6_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND A6_COD = '" + cCod + "' "

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		lAchei := (cAlias)->(!Eof())
		(cAlias)->(DbCloseArea())
	EndIf

Return lAchei

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606BcF
Confere o banco do chaveamento na SA6 da filial de cada registro marcado
(chamado 001050). Faltou em alguma: informa quais e pergunta se continua so
nas filiais validas ou aborta. Faltou em todas: avisa e aborta.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param cBco, character, banco
@param aMarc, array, linhas marcadas; volta so com as das filiais validas
@param aFora, array, volta com as linhas das filiais sem o banco
@return logical, .T. se pode gravar
/*/
//-------------------------------------------------------------------
Static Function F21606BcF(cBco, aMarc, aFora)
	Local aFil := {}
	Local aOk := {}
	Local cLst := ""
	Local cMsg := ""
	Local nRuim := 0
	Local nPos := 0
	Local nI := 0

	// filiais dos registros: {filial, quantidade, banco existe}
	For nI := 1 To Len(aMarc)
		nPos := aScan(aFil, {|x| x[1] == aMarc[nI][22]})
		If nPos == 0
			aAdd(aFil, {aMarc[nI][22], 0, F21606Bco(cBco, aMarc[nI][22])})
			nPos := Len(aFil)
		EndIf
		aFil[nPos][2] += 1
	Next nI
	For nI := 1 To Len(aFil)
		If !aFil[nI][3]
			nRuim++
			cLst += AllTrim(aFil[nI][1]) + " - " + AllTrim(FWFilialName(cEmpAnt, aFil[nI][1])) + " (" + cValToChar(aFil[nI][2]) + " registro(s))" + CRLF
		EndIf
	Next nI
	If nRuim == 0
		Return .T.
	EndIf

	cMsg := "O banco " + AllTrim(cBco) + " não está cadastrado na(s) filial(is):" + CRLF + CRLF + cLst + CRLF
	If nRuim == Len(aFil)
		MsgAlert(cMsg + "Nada foi gravado.", "EIC03")
		Return .F.
	EndIf
	cMsg += "Continuar: grava somente os registros das filiais em que o banco existe." + CRLF + "Abortar: nada é gravado."
	If Aviso("EIC03 - Banco não cadastrado", cMsg, {"Continuar", "Abortar"}, 3) <> 1
		Return .F.
	EndIf

	For nI := 1 To Len(aMarc)
		nPos := aScan(aFil, {|x| x[1] == aMarc[nI][22]})
		If aFil[nPos][3]
			aAdd(aOk, aMarc[nI])
		Else
			aAdd(aFora, aMarc[nI])
		EndIf
	Next nI
	aMarc := aOk

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Grv
Grava a linha nova da acao copiando os recnos da linha marcada.
U_F0121609 so grava se a linha marcada ainda for a ativa do titulo.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.1.0
@return array, {logical, recno novo, mensagem}
/*/
//-------------------------------------------------------------------
Static Function F21606Grv(nRec, cAcao, cNome, cNovo, cBco, cMot)
	Local aRet := {.F., 0, "Falha de gravacao."}
	Local aCpos := {}
	Local aPares := {}
	Local nI := 0
	Local nPos := 0
	Local nRecWb := 0
	Local cMsgSwb := ""
	Local cObsAnt := ""
	Local cObsP55 := ""

	aCpos := { ;
		"P55_FILORI", "P55_WAHAWB", "P55_WBPARC", "P55_MOEDA", ;
		"P55_FORN", "P55_LOJA", "P55_NUMSE2", "P55_TIPSE2", ;
		"P55_RECWA", "P55_RECWB", "P55_RECE2", "P55_W6HAWB", ;
		"P55_RECW6", "P55_RECSE2", "P55_WAHWBA", "P55_WBPARA", ;
		"P55_RECWAA", "P55_RECWBA", "P55_RECE2A", "P55_RECE1A", "P55_CLSFIN" }

	If !FindFunction("U_F0121609")
		aRet[3] := "Rotina U_F0121609 nao compilada."
		Return aRet
	EndIf

	dbSelectArea("P55")
	P55->(dbGoto(nRec))
	If P55->(Eof()) .Or. P55->(RecNo()) <> nRec
		aRet[3] := "Registro de origem nao encontrado."
		Return aRet
	EndIf

	If P55->(FieldPos("P55_RECWB")) > 0
		nRecWb := P55->P55_RECWB
	EndIf
	// titulo INV nasce na P55 sem P55_RECWB: a observacao vai para a parcela do processo D (retorno CAOA 09/11/2026)
	If nRecWb <= 0 .And. AllTrim(P55->P55_TIPSE2) == "INV"
		nRecWb := F21606WbD()
	EndIf

	// PA vinculado a carta de credito (EIC08): o texto da carta fica no inicio do
	// P55_OBSERV da linha ativa ("Carta <n> rev. <r> - Vínculo do PA ..."). A linha nova
	// leva o texto da carta e, depois de " | ", o motivo, para o EIC08 achar ao desvincular (08/11/2026)
	cObsP55 := cMot
	If P55->(FieldPos("P55_OBSERV")) > 0
		cObsAnt := AllTrim(P55->P55_OBSERV)
		If Left(cObsAnt, 6) == "Carta " .And. "Vínculo do PA" $ cObsAnt
			nPos := At(" | ", cObsAnt)
			cObsP55 := AllTrim(IIf(nPos > 0, Left(cObsAnt, nPos - 1), cObsAnt)) + " | " + cMot
		EndIf
	EndIf

	aAdd(aPares, {"P55_OPERAC", "9"})
	aAdd(aPares, {"P55_DSCOPE", "Governanca"})
	aAdd(aPares, {"P55_ACAO", cAcao})
	aAdd(aPares, {"P55_DSCACA", cNome})
	aAdd(aPares, {"P55_BLOQUE", cNovo})
	aAdd(aPares, {"P55_CHAVEA", cBco})
	aAdd(aPares, {"P55_OBSERV", cObsP55})
	For nI := 1 To Len(aCpos)
		nPos := P55->(FieldPos(aCpos[nI]))
		If nPos > 0
			aAdd(aPares, {aCpos[nI], P55->(FieldGet(nPos))})
		EndIf
	Next nI

	aRet := U_F0121609(aPares, .F., nRec)
	If aRet[1] .And. nRecWb > 0
		cMsgSwb := F21606Swb(nRecWb, cNome, cMot)
		If !Empty(cMsgSwb)
			aRet[3] := cMsgSwb
		EndIf
	EndIf

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606WbD
RecNo da parcela de cambio do processo D (WB_PO_DI = D) do titulo INV
da linha posicionada da P55: mesmo embarque, numero, fornecedor, loja
e parcela (o INV nasce na P55 sem P55_RECWB). Nao achou: 0.

@type static function
@author Joni
@since 09/11/2026
@version 1.0.0
@return numeric, RecNo do SWB ou 0
/*/
//-------------------------------------------------------------------
Static Function F21606WbD()
	Local nRec := 0
	Local cAlias := ""
	Local cQuery := ""

	cQuery := "SELECT MIN(SWB.R_E_C_N_O_) AS RECWB FROM " + RetSqlName("SWB") + " SWB " + CRLF
	cQuery += "WHERE SWB.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND SWB.WB_FILIAL = '" + StrTran(xFilial("SWB"), "'", "''") + "' " + CRLF
	cQuery += "AND SWB.WB_PO_DI = 'D' " + CRLF
	cQuery += "AND TRIM(SWB.WB_HAWB) = '" + StrTran(AllTrim(P55->P55_W6HAWB), "'", "''") + "' " + CRLF
	cQuery += "AND TRIM(SWB.WB_NUMDUP) = '" + StrTran(AllTrim(P55->P55_NUMSE2), "'", "''") + "' " + CRLF
	cQuery += "AND SWB.WB_FORN = '" + StrTran(P55->P55_FORN, "'", "''") + "' " + CRLF
	cQuery += "AND SWB.WB_LOJA = '" + StrTran(P55->P55_LOJA, "'", "''") + "' " + CRLF
	cQuery += "AND TRIM(SWB.WB_PARCELA) = '" + StrTran(AllTrim(P55->P55_WBPARC), "'", "''") + "' "

	If Empty(AllTrim(P55->P55_W6HAWB)) .Or. Empty(AllTrim(P55->P55_NUMSE2))
		Return 0
	EndIf
	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			nRec := (cAlias)->RECWB
			If ValType(nRec) <> "N"
				nRec := Val(cValToChar(nRec))
			EndIf
		EndIf
		(cAlias)->(DbCloseArea())
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606WD
Subconsulta com o campo da parcela do processo D do titulo INV (mesma
regra da coluna Invoice). Espera o apelido P55 na consulta.

@type static function
@author Joni
@since 09/11/2026
@version 1.0.0
@param cCampo, character, campo do SWB
@return character, subconsulta entre parenteses
/*/
//-------------------------------------------------------------------
Static Function F21606WD(cCampo)
	Local cSub := ""

	cSub := "(SELECT MAX(TRIM(SWBI." + cCampo + ")) FROM " + RetSqlName("SWB") + " SWBI WHERE SWBI.D_E_L_E_T_ = ' ' "
	cSub += "AND SWBI.WB_FILIAL = '" + StrTran(xFilial("SWB"), "'", "''") + "' AND SWBI.WB_PO_DI = 'D' "
	cSub += "AND TRIM(SWBI.WB_HAWB) = TRIM(P55.P55_W6HAWB) AND TRIM(SWBI.WB_NUMDUP) = TRIM(P55.P55_NUMSE2) "
	cSub += "AND SWBI.WB_FORN = P55.P55_FORN AND SWBI.WB_LOJA = P55.P55_LOJA AND TRIM(SWBI.WB_PARCELA) = TRIM(P55.P55_WBPARC))"

Return cSub

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Vin
Expressao SQL da coluna Vinculacoes (retorno CAOA de 09/11/2026):
- carta de credito: "L/C: <numero>/<revisao>". Vem do texto da carta no
  P55_OBSERV ("Carta <n> rev. <r> - ...", gravado pelo EIC08) ou, sem ele,
  da carta da parcela (WB_XLC) com a maior revisao da P57;
- contrato FINIMP da parcela (WB_XFINIMP, ou da parcela do processo D no
  titulo INV): "FINIMP: <contrato>".
Espera os apelidos P55 e SWB na consulta.

@type static function
@author Joni
@since 09/11/2026
@version 1.0.0
@return character, expressao (pode dar NULL)
/*/
//-------------------------------------------------------------------
Static Function F21606Vin()
	Local cExp := ""
	Local cObs := ""
	Local cNum := ""
	Local cRev := ""

	cObs := "UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(P55.P55_OBSERV, 80, 1))"
	cNum := "REGEXP_SUBSTR(" + cObs + ", '^Carta ([^ ]+) rev\. ([^ ]+)', 1, 1, NULL, 1)"
	cRev := "REGEXP_SUBSTR(" + cObs + ", '^Carta ([^ ]+) rev\. ([^ ]+)', 1, 1, NULL, 2)"

	cExp := "CASE "
	// retorno CAOA 11/11/2026: a receber do Repatriamento compensado contra o PA (P56_USUCOM preenchido)
	If F21606Cpo("P56_USUCOM")
		cExp += "WHEN " + F21606Cmp() + " THEN 'Repatr. Compensado' "
	EndIf
	cExp += "WHEN " + cNum + " IS NOT NULL THEN 'L/C: ' || " + cNum + " || '/' || " + cRev + " "
	If F21606Cpo("WB_XLC") .And. F21606Cpo("P57_NUMLC") .And. F21606Cpo("P57_REVLC")
		cExp += "WHEN TRIM(SWB.WB_XLC) IS NOT NULL THEN 'L/C: ' || TRIM(SWB.WB_XLC) || NVL((SELECT CASE WHEN MAX(TRIM(P57.P57_REVLC)) IS NOT NULL THEN '/' || MAX(TRIM(P57.P57_REVLC)) END FROM " + RetSqlName("P57") + " P57 "
		cExp += "WHERE P57.D_E_L_E_T_ = ' ' AND P57.P57_FILIAL = '" + StrTran(xFilial("P57"), "'", "''") + "' AND TRIM(P57.P57_NUMLC) = TRIM(SWB.WB_XLC)), '') "
	EndIf
	If F21606Cpo("WB_XFINIMP")
		cExp += "WHEN TRIM(SWB.WB_XFINIMP) IS NOT NULL THEN 'FINIMP: ' || TRIM(SWB.WB_XFINIMP) "
		cExp += "WHEN P55.P55_RECWB = 0 AND TRIM(P55.P55_TIPSE2) = 'INV' AND " + F21606WD("WB_XFINIMP") + " IS NOT NULL THEN 'FINIMP: ' || " + F21606WD("WB_XFINIMP") + " "
	EndIf
	cExp += "ELSE NULL END"

Return cExp

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Vc
Expressao SQL do indicador de vinculo da linha (VINC), que alimenta a
legenda e a coluna Status: C = carta de credito, F = FINIMP, N = nenhum.
Segue a mesma ordem da coluna Vinculacoes (F21606Vin): a carta vale pelo
texto do EIC08 no P55_OBSERV ou pelo WB_XLC da parcela (retorno CAOA de
10/11/2026: o PA vinculado pela tela da carta continuava verde).
Espera os apelidos P55 e SWB na consulta.

@type static function
@author Joni
@since 10/11/2026
@version 1.0.0
@return character, expressao de 1 caractere
/*/
//-------------------------------------------------------------------
Static Function F21606Vc()
	Local cExp := ""
	Local cObs := ""

	cObs := "UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(P55.P55_OBSERV, 80, 1))"

	cExp := "SUBSTR(CASE WHEN TRIM(P55.P55_OPERAC) = '3' THEN 'C' "
	If F21606Cpo("P56_USUCOM")
		cExp += "WHEN " + F21606Cmp() + " THEN 'R' "
	EndIf
	cExp += "WHEN REGEXP_SUBSTR(" + cObs + ", '^Carta ([^ ]+) rev\. ([^ ]+)', 1, 1, NULL, 1) IS NOT NULL THEN 'C' "
	If F21606Cpo("WB_XLC")
		cExp += "WHEN TRIM(SWB.WB_XLC) IS NOT NULL THEN 'C' "
		cExp += "WHEN P55.P55_RECWB = 0 AND TRIM(P55.P55_TIPSE2) = 'INV' AND " + F21606WD("WB_XLC") + " IS NOT NULL THEN 'C' "
	EndIf
	If F21606Cpo("WB_XFINIMP")
		cExp += "WHEN TRIM(SWB.WB_XFINIMP) IS NOT NULL THEN 'F' "
		cExp += "WHEN P55.P55_RECWB = 0 AND TRIM(P55.P55_TIPSE2) = 'INV' AND " + F21606WD("WB_XFINIMP") + " IS NOT NULL THEN 'F' "
	EndIf
	cExp += "ELSE 'N' END, 1, 1)"

Return cExp

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Cmp
Condicao SQL: a receber (operacao 4) cuja P56 foi compensada contra o PA
(P56_USUCOM preenchido pela compensacao; o estorno limpa). Subconsulta,
para valer tambem na releitura da linha (sem a juncao da P56). Espera o
apelido SE1 na consulta.

@type static function
@author Joni
@since 11/11/2026
@version 1.0.0
@return character, condicao SQL
/*/
//-------------------------------------------------------------------
Static Function F21606Cmp()
	Local cExp := ""

	cExp := "(TRIM(P55.P55_OPERAC) = '4' AND SE1.R_E_C_N_O_ IS NOT NULL AND EXISTS (SELECT 1 FROM " + RetSqlName("P56") + " P56C "
	cExp += "WHERE P56C.D_E_L_E_T_ = ' ' AND P56C.P56_FILIAL = '" + StrTran(xFilial("P56"), "'", "''") + "' "
	cExp += "AND P56C.P56_E1PREF = SE1.E1_PREFIXO AND P56C.P56_E1NUM = SE1.E1_NUM "
	cExp += "AND P56C.P56_E1PARC = SE1.E1_PARCELA AND P56C.P56_E1TIPO = SE1.E1_TIPO "
	cExp += "AND TRIM(P56C.P56_USUCOM) IS NOT NULL))"

Return cExp

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606PaC
Condicao SQL: a linha e um PA com a parcela de adiantamento (WB_PO_DI F)
do processo de cambio. Espera os apelidos SE2 e SWB (parcela da P55).
Retorno CAOA 12/11/2026.

@type static function
@author Joni
@since 12/11/2026
@version 1.0.0
@return character, condicao SQL
/*/
//-------------------------------------------------------------------
Static Function F21606PaC()
Return "(SE2.R_E_C_N_O_ IS NOT NULL AND SWB.R_E_C_N_O_ IS NOT NULL AND SWB.WB_PO_DI = 'F' AND TRIM(SE2.E2_TIPO) = 'PA')"

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606PaS
Expressao SQL: quanto do PA ja foi associado a invoices, pela SWB (a
associacao PA x Invoice nao mexe no E2_SALDO; retorno CAOA 12/11/2026).
Soma o WB_PGTANT das parcelas D de pagamento antecipado (WB_TIPOREG P)
cuja invoice e o processo do PA (WB_INVOICE = WB_HAWB da parcela F), na
mesma parcela e filial. Pode haver varias associacoes para o mesmo PA.

@type static function
@author Joni
@since 12/11/2026
@version 1.0.0
@return character, expressao SQL numerica
/*/
//-------------------------------------------------------------------
Static Function F21606PaS()
	Local cExp := ""

	cExp := "NVL((SELECT SUM(SWBD.WB_PGTANT) FROM " + RetSqlName("SWB") + " SWBD WHERE SWBD.D_E_L_E_T_ = ' ' "
	cExp += "AND SWBD.WB_FILIAL = SWB.WB_FILIAL AND SWBD.WB_PO_DI = 'D' AND SWBD.WB_TIPOREG = 'P' "
	cExp += "AND TRIM(SWBD.WB_INVOICE) = TRIM(SWB.WB_HAWB) AND SWBD.WB_PARCELA = SWB.WB_PARCELA), 0)"

Return cExp

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606PaL
Condicao SQL: PA sem saldo pela SWB (a soma das associacoes cobre o valor
antecipado da parcela F). Retorno CAOA 12/11/2026.

@type static function
@author Joni
@since 12/11/2026
@version 1.0.0
@return character, condicao SQL
/*/
//-------------------------------------------------------------------
Static Function F21606PaL()
Return "(" + F21606PaC() + " AND SWB.WB_PGTANT > 0 AND SWB.WB_PGTANT - " + F21606PaS() + " <= 0)"

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606E2R
Expressao SQL: RecNo do titulo a pagar da propria linha da P55 (apelido P55).
Regra geral: P55_RECE2, senao P55_RECSE2. Na linha da Invoice associada a um
PA (gravada pelo EICAP100_PE), o P55_RECE2 repete o PA (P55_RECE2A) e o
titulo da linha e o INV do P55_RECSE2; usar o PA ali mostrava o saldo do PA
na Invoice (retorno CAOA 12/11/2026).

@type static function
@author Joni
@since 12/11/2026
@version 1.0.0
@return character, expressao SQL numerica
/*/
//-------------------------------------------------------------------
Static Function F21606E2R()
	Local cExp := ""

	If F21606Cpo("P55_RECE2A")
		cExp := "CASE WHEN P55.P55_RECSE2 > 0 AND P55.P55_RECE2 > 0 AND P55.P55_RECE2 = P55.P55_RECE2A THEN P55.P55_RECSE2 "
		cExp += "WHEN P55.P55_RECE2 > 0 THEN P55.P55_RECE2 ELSE P55.P55_RECSE2 END"
	Else
		cExp := "CASE WHEN P55.P55_RECE2 > 0 THEN P55.P55_RECE2 ELSE P55.P55_RECSE2 END"
	EndIf

Return cExp

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Ass
Filtro SQL da carga do monitor (apelido P55): a Invoice associada a um PA
aparece uma vez so (retorno CAOA 13/11/2026). A associacao (EICAP100_PE)
grava uma linha ativa a mais para o titulo INV (P55_RECSE2 = INV,
P55_RECE2 = P55_RECE2A = PA), alem da linha da inclusao da Invoice
(P55_RECSE2 = INV, P55_RECE2 = 0). Desde a 1.12.0 as duas mostram o INV.
Sai da lista a linha da associacao quando:
- o titulo tem outra linha ativa da P55 (mesma filial e P55_RECSE2, fora
  a carta de credito) que nao e associacao e mostra o mesmo titulo
  (P55_RECE2 = 0 ou = P55_RECSE2); e
- a linha da associacao nao tem bloqueio nem chaveamento proprio
  (P55_BLOQUE B/C ou P55_CHAVEA): bloqueio gravado por essa chave continua
  visivel, para poder ser desbloqueado.
Sem a outra linha, a da associacao continua (o titulo nao some).
Bloquear/Desbloquear/Chavear na linha que fica gravam pela chave dela
(U_F0121609), como antes, e a liquidacao le as duas chaves (EIC03P55Cnd).
Sem o campo P55_RECE2A no dicionario: vazio (nada muda).

@type static function
@author Joni
@since 13/11/2026
@version 1.0.0
@return character, trecho do WHERE (comeca com AND) ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21606Ass()
	Local cExp := ""

	If F21606Cpo("P55_RECE2A")
		cExp := "AND NOT (P55.P55_RECSE2 > 0 AND P55.P55_RECE2 > 0 AND P55.P55_RECE2 = P55.P55_RECE2A " + CRLF
		cExp += "AND NVL(TRIM(P55.P55_OPERAC), ' ') <> '3' " + CRLF
		cExp += "AND NVL(TRIM(P55.P55_BLOQUE), ' ') NOT IN ('B', 'C') AND TRIM(P55.P55_CHAVEA) IS NULL " + CRLF
		cExp += "AND EXISTS (SELECT 1 FROM " + RetSqlName("P55") + " P55I WHERE P55I.D_E_L_E_T_ = ' ' " + CRLF
		cExp += "AND P55I.P55_FILIAL = P55.P55_FILIAL AND P55I.P55_ATIVO = 'S' " + CRLF
		cExp += "AND P55I.P55_RECSE2 = P55.P55_RECSE2 AND P55I.R_E_C_N_O_ <> P55.R_E_C_N_O_ " + CRLF
		cExp += "AND NVL(TRIM(P55I.P55_OPERAC), ' ') <> '3' " + CRLF
		cExp += "AND NOT (P55I.P55_RECE2 > 0 AND P55I.P55_RECE2 = P55I.P55_RECE2A) " + CRLF
		cExp += "AND (P55I.P55_RECE2 = 0 OR P55I.P55_RECE2 = P55I.P55_RECSE2))) " + CRLF
	EndIf

Return cExp

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Cpo
Campo existe no dicionario (SX3).

@type static function
@author Joni
@since 09/11/2026
@version 1.0.0
@param cCampo, character, nome do campo
@return logical
/*/
//-------------------------------------------------------------------
Static Function F21606Cpo(cCampo)
	Local aTam := {}

	aTam := TamSX3(cCampo)

Return ValType(aTam) == "A" .And. Len(aTam) > 0 .And. aTam[1] > 0

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Txt
Texto da coluna Status (retorno CAOA 09/11/2026): tipo do registro
(CP/CR), posicao (Aberto/Liquidado), situacao no Import (Liberado,
Bloqueado, Chaveado), no financeiro (Liberado/Bloqueado) e vinculo
(Nao vinculado, Carta de Credito, FINIMP). Le a linha da E3MON.

@type static function
@author Joni
@since 09/11/2026
@version 1.0.0
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606Txt()
	Local cTxt := ""
	Local cOpe := ""

	If Select("E3MON") == 0 .Or. E3MON->(Eof())
		Return ""
	EndIf
	cOpe := AllTrim(E3MON->OPERAC)
	If cOpe == "3"
		Return "Carta de Credito"
	EndIf

	cTxt := IIf(cOpe == "4", "CR", "CP")
	Do Case
		Case AllTrim(E3MON->POSIC) == "L"
			cTxt += " | Liquidado"
		Case AllTrim(E3MON->POSIC) == "P"
			cTxt += " | Baixa Parcial"
		Case AllTrim(E3MON->POSIC) == "A"
			cTxt += " | Aberto"
		Case cOpe == "4" .And. AllTrim(E3MON->BLQFIN) == "1"
			cTxt += " | Titulo nao localizado"
	EndCase
	If cOpe <> "4"
		Do Case
			Case AllTrim(E3MON->BLOQUE) == "B"
				cTxt += " | Import: Bloqueado"
			Case AllTrim(E3MON->BLOQUE) == "C"
				cTxt += " | Import: Chaveado"
			Otherwise
				cTxt += " | Import: Liberado"
		EndCase
		cTxt += IIf(AllTrim(E3MON->BLQFIN) == "B", " | Financ.: Bloqueado", " | Financ.: Liberado")
	EndIf
	Do Case
		Case AllTrim(E3MON->VINC) == "C"
			cTxt += " | Carta de Credito"
		Case AllTrim(E3MON->VINC) == "F"
			cTxt += " | FINIMP"
		Case AllTrim(E3MON->VINC) == "R"
			cTxt += " | Repatr. Compensado"
		Otherwise
			cTxt += " | Nao vinculado"
	EndCase

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Bxd
Titulo a pagar do item ja baixado (E2_SALDO zero). Usa o RecNo do SE2
do rastro (P55_RECE2, senao P55_RECSE2). Sem titulo localizado: .F.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param aItem, array, item marcado (F21606Mar)
@return logical, .T. se baixado
/*/
//-------------------------------------------------------------------
Static Function F21606Bxd(aItem)
	Local lBxd := .F.
	Local nRec := 0
	Local cAlias := ""

	// 12/11/2026: mesmo titulo que o monitor mostra na linha (F21606E2R: Invoice associada a PA usa o INV)
	If ValType(aItem[1]) == "N" .And. aItem[1] > 0
		nRec := aItem[1]
	EndIf
	If nRec <= 0
		Return .F.
	EndIf

	cAlias := MPSysOpenQuery("SELECT SE2.E2_SALDO FROM " + RetSqlName("P55") + " P55 JOIN " + RetSqlName("SE2") + " SE2 ON SE2.R_E_C_N_O_ = " + F21606E2R() + ;
		" AND SE2.D_E_L_E_T_ = ' ' WHERE P55.R_E_C_N_O_ = " + cValToChar(nRec) + " AND (P55.P55_RECE2 > 0 OR P55.P55_RECSE2 > 0)")
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			lBxd := (cAlias)->E2_SALDO <= 0
		EndIf
		(cAlias)->(DbCloseArea())
	EndIf

Return lBxd

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Fal
Grava no rastro a acao que falhou num titulo (MIT: log em tabela de
todas as acoes). Linha nova da P55, operacao 9, NAO ativa (nao muda a
situacao do titulo): P55_DSCACA "<acao> - Falha", P55_OBSERV
"<motivo> | Falha: <mensagem>", bloqueio e banco atuais do titulo.
Falha aqui so vai para o ConOut: o log em tela ja mostra a falha.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param nRec, numeric, RecNo da linha ativa do titulo na P55
@param cAcao, character, BL, DB ou CH
@param cNome, character, nome da acao
@param cMot, character, motivo digitado
@param cMsg, character, mensagem da falha
@param lFalha, logical, .F. = acao feita (historico do Classificar, chamado 001050)
@return logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F21606Fal(nRec, cAcao, cNome, cMot, cMsg, lFalha)
	Local lOk := .F.
	Local lLock := .F.
	Local aCpos := {}
	Local aVal := {}
	Local nI := 0
	Local nPos := 0
	Local cCodUsr := ""
	Local bErro := NIL
	Local oErr := NIL

	Default lFalha := .T.

	aCpos := { ;
		"P55_FILORI", "P55_WAHAWB", "P55_WBPARC", "P55_MOEDA", ;
		"P55_FORN", "P55_LOJA", "P55_NUMSE2", "P55_TIPSE2", ;
		"P55_RECWA", "P55_RECWB", "P55_RECE2", "P55_W6HAWB", ;
		"P55_RECW6", "P55_RECSE2", "P55_WAHWBA", "P55_WBPARA", ;
		"P55_RECWAA", "P55_RECWBA", "P55_RECE2A", "P55_RECE1A", ;
		"P55_RECE1", "P55_BLOQUE", "P55_CHAVEA", "P55_CLSFIN" }

	dbSelectArea("P55")
	P55->(dbGoto(nRec))
	If P55->(Eof()) .Or. P55->(RecNo()) <> nRec
		ConOut("[F0121606] - Falha nao gravada no rastro: linha de origem nao encontrada. " + DToC(Date()) + " " + Time())
		Return .F.
	EndIf
	For nI := 1 To Len(aCpos)
		nPos := P55->(FieldPos(aCpos[nI]))
		If nPos > 0
			aAdd(aVal, {nPos, P55->(FieldGet(nPos))})
		EndIf
	Next nI

	cCodUsr := RetCodUsr()
	bErro := ErrorBlock({|oE| Break(oE)})
	Begin Sequence
		RecLock("P55", .T.)
		lLock := .T.
		P55->P55_FILIAL := xFilial("P55")
		P55->P55_ID := FWUUIDV4()
		P55->P55_CODUSR := cCodUsr
		P55->P55_NOMUSR := UsrRetName(cCodUsr)
		P55->P55_DATA := Date()
		P55->P55_HORA := Time()
		P55->P55_OPERAC := "9"
		P55->P55_DSCOPE := "Governanca"
		P55->P55_ACAO := cAcao
		P55->P55_DSCACA := AllTrim(cNome) + IIf(lFalha, " - Falha", "")
		For nI := 1 To Len(aVal)
			P55->(FieldPut(aVal[nI][1], aVal[nI][2]))
		Next nI
		P55->P55_OBSERV := AllTrim(cMot) + IIf(lFalha, " | Falha: " + AllTrim(cMsg), "")
		If P55->(FieldPos("P55_ATIVO")) > 0
			P55->P55_ATIVO := "N"
		EndIf
		P55->(MsUnLock())
		lLock := .F.
		lOk := .T.
	Recover Using oErr
		If lLock
			P55->(MsUnLock())
		EndIf
		ConOut("[F0121606] - Falha nao gravada no rastro: " + IIf(ValType(oErr) == "O", AllTrim(oErr:Description), "") + " " + DToC(Date()) + " " + Time())
	End Sequence
	ErrorBlock(bErro)

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Swb
Acrescenta o motivo na observacao da parcela SWB.

@type static function
@author Pedro Henrique
@since 03/11/2026
@version 1.0.0
@param nRecWb, numeric, recno da SWB
@param cNome, character, rotulo da acao
@param cMot, character, motivo digitado
@return character, vazio ou aviso de falha
/*/
//-------------------------------------------------------------------
Static Function F21606Swb(nRecWb, cNome, cMot)
	Local cMsg := ""
	Local aArea := {}
	Local aTam := {}
	Local cLinha := ""
	Local cAtual := ""
	Local lLock := .F.
	Local nPos := 0

	Default nRecWb := 0
	Default cNome := ""
	Default cMot := ""

	If nRecWb <= 0
		Return ""
	EndIf

	aTam := TamSX3("WB_XOBSERV")
	If ValType(aTam) <> "A" .Or. Len(aTam) < 1 .Or. aTam[1] <= 0
		Return ""
	EndIf

	aArea := GetArea()
	dbSelectArea("SWB")
	SWB->(dbGoto(nRecWb))
	If SWB->(Eof()) .Or. SWB->(RecNo()) <> nRecWb .Or. SWB->(Deleted())
		RestArea(aArea)
		Return ""
	EndIf

	nPos := SWB->(FieldPos("WB_XOBSERV"))
	If nPos <= 0
		RestArea(aArea)
		Return ""
	EndIf

	cLinha := AllTrim(cNome) + " " + DToC(dDataBase) + " | " + Left(Time(), 5) + " "
	cLinha += AllTrim(UsrRetName(RetCodUsr())) + " " + AllTrim(cMot) + CRLF

	Begin Sequence
		lLock := RecLock("SWB", .F.)
		If lLock
			cAtual := SWB->(FieldGet(nPos))
			If ValType(cAtual) == "C" .Or. ValType(cAtual) == "M"
				cAtual := cValToChar(cAtual)
			Else
				cAtual := ""
			EndIf
			If !Empty(cAtual) .And. Right(cAtual, 2) <> CRLF
				cAtual += CRLF
			EndIf
			cAtual += cLinha
			SWB->(FieldPut(nPos, cAtual))
			SWB->(MsUnLock())
			lLock := .F.
		Else
			cMsg := "P55 gravada. Falha ao gravar observacao da parcela."
		EndIf
	Recover
		If lLock
			SWB->(MsUnLock())
		EndIf
		cMsg := "P55 gravada. Falha ao gravar observacao da parcela."
	End Sequence

	RestArea(aArea)

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Atu
Atualiza a linha da grade com a linha ativa recem gravada.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param aItem, array, linha marcada; posicao 18 e o recno da E3MON
@param nRec, numeric, recno da linha nova na P55
@param cNovo, character, P55_BLOQUE gravado
@param cBco, character, P55_CHAVEA gravado
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Atu(aItem, nRec, cNovo, cBco)
	Local nRecTmp := 0

	Default cBco := ""

	If Select("E3MON") == 0 .Or. nRec <= 0
		Return NIL
	EndIf
	nRecTmp := aItem[18]
	E3MON->(dbGoto(nRecTmp))
	If E3MON->(Eof()) .Or. E3MON->(RecNo()) <> nRecTmp
		Return NIL
	EndIf
	RecLock("E3MON", .F.)
	E3MON->OK := Space(2)
	E3MON->BLOQUE := cNovo
	E3MON->CHAVEA := cBco
	E3MON->RECP55 := nRec
	If AllTrim(cNovo) == "B" .Or. AllTrim(cNovo) == "C"
		E3MON->NOMUSR := UsrRetName(RetCodUsr())
		E3MON->DTACAO := Date()
		E3MON->HORA := Time()
	Else
		E3MON->NOMUSR := Space(50)
		E3MON->DTACAO := CToD("")
		E3MON->HORA := Space(8)
	EndIf
	E3MON->(MsUnLock())
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Det
Linha de detalhe do log de tela.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606Det(aItem, cBco, cMot, cSts, cMsg)
	Local cLin := ""
	Local cObs := ""

	cObs := StrTran(StrTran(cMot, Chr(13), " "), Chr(10), " ")
	cMsg := StrTran(StrTran(cMsg, Chr(13), " "), Chr(10), " ")
	cLin := AllTrim(aItem[22]) + ";" + AllTrim(aItem[7]) + ";"
	cLin += AllTrim(aItem[8]) + ";" + AllTrim(aItem[9]) + ";"
	cLin += AllTrim(aItem[10]) + ";" + AllTrim(aItem[11]) + ";"
	cLin += AllTrim(aItem[12]) + ";" + AllTrim(cBco) + ";"
	cLin += cObs + ";" + cSts + ";" + cMsg

Return cLin

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Cab
Monta o texto completo do log.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606Cab(cNome, cIni, nSeg, nOk, nFal, aLin)
	Local cLog := ""
	Local cCod := ""
	Local nI := 0

	cCod := RetCodUsr()
	cLog := "Data: " + DToC(Date()) + CRLF
	cLog += "Hora: " + Time() + CRLF
	cLog += "Usuario: " + AllTrim(cCod) + " " + AllTrim(UsrRetName(cCod)) + CRLF
	cLog += "Acao: " + cNome + CRLF
	cLog += "//" + CRLF
	For nI := 1 To Len(aLin)
		cLog += aLin[nI] + CRLF
	Next nI
	cLog += "//" + CRLF
	cLog += "Inicio: " + cIni + CRLF
	cLog += "Fim: " + DToC(Date()) + " " + Time() + CRLF
	cLog += "Tempo total: " + cValToChar(Int(nSeg)) + " Segundo(s)" + CRLF
	cLog += "Sucesso: " + cValToChar(nOk) + CRLF
	cLog += "Falha: " + cValToChar(nFal) + CRLF
	cLog += "Total: " + cValToChar(nOk + nFal) + CRLF

Return cLog

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Log
Exibe o log e permite salvar em txt.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@param cLog, character, texto
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Log(cLog)
	
	Local cTexto := ""
	Local oMemo
	Local oFont
	Local oDlgLog 
	Local cMask := "Arquivos Texto" + "(*.TXT)|*.txt|"
	Local cFile := ""
	
	cTexto := cLog

	Define Font oFont Name "Mono AS" Size 5, 12

	Define MsDialog oDlgLog Title "Atualizacao concluida." From 3, 0 to 340, 417 Pixel

	@ 5, 5 Get oMemo Var cTexto Memo Size 200, 145 Of oDlgLog Pixel
	oMemo:bRClicked := { || AllwaysTrue() }
	oMemo:oFont     := oFont

	Define SButton From 153, 175 Type  1 Action oDlgLog:End() Enable Of oDlgLog Pixel
	Define SButton From 153, 145 Type 13 Action ( cFile := cGetFile( cMask, "" ), If( cFile == "", .T., ;
	MemoWrite( cFile, cTexto ) ) ) Enable Of oDlgLog Pixel

	Activate MsDialog oDlgLog Center
 
Return NIL


//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Fim
Fecha e apaga a temporaria do monitor.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Fim()
	aSayTot := {}
	aTotMon := {{}, {}, {}, {}}
	oBrw := Nil
	If ValType(oTmp) == "O"
		oTmp:Delete()
		oTmp := Nil
	EndIf
	If Select("E3MON") > 0
		E3MON->(dbCloseArea())
	EndIf
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606BR
Monta o FWMBrowse do monitor no painel da grade.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@param oPan, object, painel da grade
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606BR(oPan)
	Local aCols := {}
	Local aDef := {}
	Local aLeg := {}
	Local oCol
	Local nI := 0
	Local cCmp := ""

	// colunas: F21606Def, a mesma lista da exportacao (chamado 001011)
	aDef := F21606Def()

	For nI := 1 To Len(aDef)
		cCmp := aDef[nI][1]
		oCol := FWBrwColumn():New()
		If cCmp == "STATUS"
			oCol:SetData({|| F21606Txt()})
		Else
			oCol:SetData(&("{|| E3MON->" + cCmp + "}"))
		EndIf
		oCol:SetTitle(aDef[nI][2])
		oCol:SetSize(aDef[nI][3])
		If cCmp == "VALOR"
			oCol:SetType("N")
			oCol:SetDecimal(2)
			oCol:SetPicture("@E 99,999,999,999.99")
		Else
			oCol:SetDecimal(0)
		EndIf
		aAdd(aCols, oCol)
	Next nI

	oBrw := FWBrowse():New()
	oBrw:SetOwner(oPan)
	oBrw:SetDataTable(.T.)
	oBrw:DisableConfig()
	oBrw:DisableReport()
	oBrw:DisableFilter()
	oBrw:SetAlias("E3MON")
	oBrw:AddMarkColumns( ;
		{|| IIf(AllTrim(E3MON->OK) == AllTrim(cMarcaMon) .And. !Empty(cMarcaMon), "LBOK", "LBNO")}, ;
		{|| F21606M1()}, ;
		{|| F21606MA()} )
	// chamado 001011: as legendas vem de F21606LgD, a mesma lista que da o texto da Legenda na exportacao
	aLeg := F21606LgD()
	For nI := 1 To Len(aLeg)
		oBrw:AddLegend(aLeg[nI][1], aLeg[nI][2], aLeg[nI][3], "001")
	Next nI
	oBrw:SetColumns(aCols)
	// Legenda dinamica: ao mudar de linha rele a situacao do titulo no banco
	oBrw:SetChange({|| F21606Ref()})

	If ValType(oBrw:aColumns) == "A" .And. Len(oBrw:aColumns) > 0
		oBrw:aColumns[1]:SetTitle("*")
		oBrw:aColumns[2]:SetTitle("Legenda")
	EndIf
	
	oBrw:Activate()

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606M1
Marca ou desmarca a linha corrente.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606M1()
	If Select("E3MON") == 0 .Or. E3MON->(Eof())
		Return NIL
	EndIf
	RecLock("E3MON", .F.)
	If AllTrim(E3MON->OK) == AllTrim(cMarcaMon) .And. !Empty(cMarcaMon)
		E3MON->OK := Space(2)
	Else
		E3MON->OK := cMarcaMon
	EndIf
	E3MON->(MsUnLock())
	F21606Tot()
	If ValType(oBrw) == "O"
		oBrw:Refresh()
	EndIf
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606MA
Inverte a marca de todas as linhas.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606MA()
	Local nRec := 0

	If Select("E3MON") == 0
		Return NIL
	EndIf
	nRec := E3MON->(RecNo())
	E3MON->(dbGoTop())
	While E3MON->(!Eof())
		RecLock("E3MON", .F.)
		If AllTrim(E3MON->OK) == AllTrim(cMarcaMon) .And. !Empty(cMarcaMon)
			E3MON->OK := Space(2)
		Else
			E3MON->OK := cMarcaMon
		EndIf
		E3MON->(MsUnLock())
		E3MON->(dbSkip())
	EndDo
	F21606Tot()
	E3MON->(dbGoTo(nRec))
	If nRec > 0 .And. ValType(oBrw) == "O"
		oBrw:GoTo(nRec, .T.)
	EndIf
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606NC
Reabre o filtro e recarrega a grade sem fechar a tela.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606NC()
	Local aNovo := {}
	Local aFil := {}
	Local nQtd := 0

	// chamado 001050: a janela de filiais vem antes do filtro, com as filiais da consulta atual marcadas
	aFil := F21606SFl(IIf(Len(aFiltAt) >= 14, aFiltAt[14], {}))
	If ValType(aFil) <> "A"
		Return NIL
	EndIf
	aNovo := F21606Flt()
	If aNovo == NIL
		Return NIL
	EndIf
	aNovo[14] := aFil
	aFiltAt := aClone(aNovo)
	nQtd := F21606Car(aNovo)
	F21606Tot()
	If nQtd <= 0
		MsgInfo("Nenhum registro encontrado.", "EIC03")
	EndIf
	If ValType(oBrw) == "O"
		oBrw:GoTop(.T.)
		oBrw:Refresh()
	EndIf
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606AD
Atualizar Dados (retorno CAOA 11/11/2026): refaz a consulta atual, com o
mesmo filtro, sem abrir o filtro de novo.

@type static function
@author Joni
@since 11/11/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606AD()
	Local nQtd := 0

	If Len(aFiltAt) == 0
		Return F21606NC()
	EndIf
	nQtd := F21606Car(aFiltAt)
	F21606Tot()
	If nQtd <= 0
		MsgInfo("Nenhum registro encontrado.", "EIC03")
	EndIf
	If ValType(oBrw) == "O"
		oBrw:GoTop(.T.)
		oBrw:Refresh()
	EndIf
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Def
Colunas da grade (campo da E3MON, titulo, tamanho), na ordem da tela.
A mesma lista monta a grade (F21606BR) e a exportacao (F21606Dad).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@return array, {campo, titulo, tamanho}
/*/
//-------------------------------------------------------------------
Static Function F21606Def()
	Local aDef := {}

	// retorno CAOA 09/11/2026: coluna Status (texto) no lugar da segunda legenda; Forn/Cliente, Loja,
	// Razao Social, Moeda e Valor
	aDef := { 									 		 ;
				{"STATUS"	,"Status"		,46}		,;
				{"ORIGEM"	,"Origem"		,26}		,;
				{"CARTA"	,"Vinculações"	,22}		,;
				{"FILIAL"	,"Filial"		,10}		,;
				{"CODCF"	,"Forn/Cliente"	,08}		,;
				{"LOJCF"	,"Loja"			,04}		,;
				{"NOMCF"	,"Razao Social"	,30}		,;
				{"POPI"		,"PO/PI"		,15}		,;
				{"EMBARQ"	,"Embarque"		,30}		,;
				{"INVOIC"	,"Invoice"		,15}		,;
				{"REFER"	,"Referência"	,20}		,;
				{"NRCLAI"	,"Claim Number"	,20}		,;
				{"NFREEM"	,"NF Reembolso"	,12}		,;
				{"SERREE"	,"Série NF Reembolso"	,06}		,;
				{"PREFIX"	,"Prefixo"		,06}		,;
				{"NUMERO"	,"Titulo"		,09}		,;
				{"PARCEL"	,"Parcela"		,06}		,;
				{"TIPO"		,"Tipo"			,04}		,;
				{"MOEDA"	,"Moeda"		,05}		,;
				{"VALOR"	,"Valor"		,14}		,;
				{"EMISSA"	,"Emissao"		,10}		,;
				{"VENCTO"	,"Vencimento"	,10}		,;
				{"DTBAIX"	,"Dt Baixa"		,10}		,;
				{"NOMUSR"	,"Usuario"		,30}		,;
				{"DTACAO"	,"Data"			,10}		,;
				{"HORA"		,"Hora"			,08}		,;
				{"CHAVEA"	,"Chavear"		,10} 		 ;
			}

	// chamado 001050: classificacao financeira, quando o campo existe na P55
	If F21606Cls()
		aAdd(aDef, {"CLSFIN", "Classifica", 30})
	EndIf

Return aDef

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606LgD
Legendas da grade (expressao sobre a E3MON, cor, texto), na ordem em
que valem: a primeira que se aplica da a cor. A mesma lista da a cor
na grade e o texto da coluna Legenda na exportacao.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@return array, {expressao, cor, texto}
/*/
//-------------------------------------------------------------------
Static Function F21606LgD()
	Local aLeg := {}

	// retorno CAOA 09/11/2026: uma so legenda, uma cor por situacao (vale a primeira que se aplica);
	// o detalhe de cada dimensao esta na coluna Status
	// retorno CAOA 10/11/2026: a carta (operacao 3) nao entra neste monitor (linha nao ativa); a cor da
	// carta passa a marcar o titulo liberado que foi vinculado a uma carta de credito (antes ficava verde)
	aAdd(aLeg, {"AllTrim(POSIC)=='L'", "BLACK", "Liquidado / baixado"})
	// retorno CAOA 11/11/2026: branco = baixa parcial (ex.: PA com sobra de saldo na associacao), menos quando bloqueado,
	// chaveado ou com bloqueio financeiro (essas cores valem mais); sai o branco do a receber nao localizado (nao ocorre aqui)
	aAdd(aLeg, {"AllTrim(POSIC)=='P'.And.!(AllTrim(BLOQUE)$'BC').And.AllTrim(BLQFIN)<>'B'", "WHITE", "Baixa Parcial"})
	aAdd(aLeg, {"AllTrim(OPERAC)=='4'", "YELLOW", "A Receber em aberto (Repatriamento, Claim, Garantia, Reembolso)"})
	aAdd(aLeg, {"AllTrim(BLOQUE)=='B'", "RED", "Bloqueado no Import"})
	aAdd(aLeg, {"AllTrim(BLOQUE)=='C'", "BLUE", "Chaveado"})
	aAdd(aLeg, {"AllTrim(BLQFIN)=='B'", "PINK", "Bloqueio financeiro"})
	aAdd(aLeg, {"AllTrim(OPERAC)=='3'.Or.AllTrim(VINC)=='C'", "ORANGE", "Vinculado a Carta de Credito"})
	aAdd(aLeg, {".T.", "GREEN", "Liberado"})

Return aLeg

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Tot
Totais do monitor (chamado 001050): soma a coluna Valor, por moeda, do a
pagar e do a receber, de todos os registros da grade e dos marcados. O mesmo
titulo em mais de uma linha (TITKEY) soma uma vez; a linha da carta de credito (operacao 3) nao e titulo e nao soma. Guarda em aTotMon e
atualiza o rodape.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Tot()
	Local aArea := GetArea()
	Local aTot := {{}, {}, {}, {}}
	Local cAlias := ""
	Local cQuery := ""
	Local nPos := 0
	Local nI := 0

	If ValType(oTmp) == "O" .And. Select("E3MON") > 0
		cQuery := "SELECT TIT.LADO, TIT.MOEDA, SUM(TIT.VALOR) AS TOTGER, SUM(TIT.VALSEL) AS TOTSEL, SUM(TIT.SELEC) AS QTDSEL FROM ( " + CRLF
		cQuery += "SELECT CASE WHEN TRIM(TMP.OPERAC) = '4' THEN 'R' ELSE 'P' END AS LADO, TMP.TITKEY, MAX(TMP.MOEDA) AS MOEDA, MAX(TMP.VALOR) AS VALOR, " + CRLF
		cQuery += "MAX(CASE WHEN TMP.OK = '" + cMarcaMon + "' THEN TMP.VALOR ELSE 0 END) AS VALSEL, " + CRLF
		cQuery += "MAX(CASE WHEN TMP.OK = '" + cMarcaMon + "' THEN 1 ELSE 0 END) AS SELEC " + CRLF
		cQuery += "FROM " + oTmp:GetRealName() + " TMP WHERE TMP.D_E_L_E_T_ = ' ' AND NVL(TRIM(TMP.OPERAC), ' ') <> '3' " + CRLF
		cQuery += "GROUP BY CASE WHEN TRIM(TMP.OPERAC) = '4' THEN 'R' ELSE 'P' END, TMP.TITKEY) TIT " + CRLF
		cQuery += "GROUP BY TIT.LADO, TIT.MOEDA ORDER BY TIT.LADO, TIT.MOEDA"
		cAlias := MPSysOpenQuery(cQuery)
		If !Empty(cAlias) .And. Select(cAlias) > 0
			While (cAlias)->(!Eof())
				nPos := IIf((cAlias)->LADO == "P", 1, 2)
				aAdd(aTot[nPos], {AllTrim((cAlias)->MOEDA), (cAlias)->TOTGER})
				If (cAlias)->QTDSEL > 0
					aAdd(aTot[nPos + 2], {AllTrim((cAlias)->MOEDA), (cAlias)->TOTSEL})
				EndIf
				(cAlias)->(DbSkip())
			EndDo
			(cAlias)->(DbCloseArea())
		EndIf
	EndIf
	RestArea(aArea)

	aTotMon := aTot
	For nI := 1 To Len(aSayTot)
		aSayTot[nI]:SetText(F21606TTi(nI) + ": " + F21606TTx(nI))
	Next nI

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606TTi
Nome de cada total do monitor.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param nTot, numeric, 1 a 4, na ordem de aTotMon
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606TTi(nTot)
	Local aTit := {"Total geral a Pagar", "Total geral a Receber", "Total selecionado a Pagar", "Total selecionado a Receber"}

Return aTit[nTot]

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606TTx
Texto de um total: o valor com a moeda; havendo mais de uma moeda, uma ao lado da outra.

@type static function
@author Joni
@since 08/12/2026
@version 1.0.0
@param nTot, numeric, 1 a 4, na ordem de aTotMon
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606TTx(nTot)
	Local cTxt := ""
	Local nI := 0

	For nI := 1 To Len(aTotMon[nTot])
		cTxt += IIf(nI > 1, "  |  ", "") + IIf(Empty(aTotMon[nTot][nI][1]), "(sem moeda)", aTotMon[nTot][nI][1]) + " "
		cTxt += AllTrim(Transform(aTotMon[nTot][nI][2], "@E 999,999,999,999.99"))
	Next nI

Return IIf(Empty(cTxt), "0,00", cTxt)

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Exp
Botao Exportar (chamado 001011): leva os registros que estao na grade
(o resultado do filtro atual, com a situacao relida na tela) para uma
planilha Excel (.xlsx) e/ou um PDF e entrega o arquivo ao usuario
(no navegador, download; no SmartClient, na pasta escolhida).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Exp()
	Local nOpc := 0
	Local aDad := {}
	Local aArqs := {}
	Local cBase := ""
	Local cFlt := ""
	Local cArq := ""

	If Select("E3MON") == 0
		Return NIL
	EndIf

	nOpc := Aviso("EIC03 - Exportar", "Exportar os registros da grade (filtro atual) para:", {"Excel", "PDF", "Excel e PDF", "Cancelar"}, 2)
	If nOpc < 1 .Or. nOpc > 3
		Return NIL
	EndIf

	FWMsgRun(, {|| F21606Tot(), aDad := F21606Dad()}, "Aguarde...", "Lendo os registros da grade")
	If Len(aDad) < 2 .Or. Len(aDad[2]) == 0
		MsgAlert("Nao ha registros na grade para exportar.", "EIC03")
		Return NIL
	EndIf

	cBase := "monitor_financeiro_" + DToS(Date()) + "_" + StrTran(Time(), ":", "")
	cFlt := F21606FTx(aFiltAt)

	If nOpc == 1 .Or. nOpc == 3
		cArq := ""
		FWMsgRun(, {|| cArq := F21606Xls(aDad, cBase, cFlt)}, "Aguarde...", "Gerando a planilha Excel")
		If !Empty(cArq)
			aAdd(aArqs, cArq)
		EndIf
	EndIf
	If nOpc == 2 .Or. nOpc == 3
		cArq := ""
		FWMsgRun(, {|| cArq := F21606Pdf(aDad, cBase, cFlt)}, "Aguarde...", "Gerando o PDF")
		If !Empty(cArq)
			aAdd(aArqs, cArq)
		EndIf
	EndIf

	If Len(aArqs) > 0
		F21606Cpy(aArqs, Len(aDad[2]))
	EndIf

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Dad
Le a E3MON na ordem da grade: cabecalho (Legenda + colunas da grade),
linhas e tipo de cada coluna. Volta a grade para a linha em que estava.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@return array, {aCab, aLin, aTip}
/*/
//-------------------------------------------------------------------
Static Function F21606Dad()
	Local aDef := F21606Def()
	Local aLeg := F21606LgD()
	Local aBlk := {}
	Local aCab := {"Legenda"}
	Local aTip := {"C"}
	Local aLin := {}
	Local aRow := {}
	Local aArea := GetArea()
	Local nRec := 0
	Local nI := 0
	Local nPos := 0
	Local xVal := Nil
	Local cLeg := ""

	For nI := 1 To Len(aLeg)
		aAdd(aBlk, &("{|| " + aLeg[nI][1] + "}"))
	Next nI
	For nI := 1 To Len(aDef)
		aAdd(aCab, aDef[nI][2])
		aAdd(aTip, IIf(aDef[nI][1] == "VALOR", "N", "C"))
	Next nI

	dbSelectArea("E3MON")
	nRec := E3MON->(RecNo())
	E3MON->(dbGoTop())
	While E3MON->(!Eof())
		cLeg := ""
		For nI := 1 To Len(aBlk)
			If Eval(aBlk[nI])
				cLeg := aLeg[nI][3]
				Exit
			EndIf
		Next nI
		aRow := {cLeg}
		For nI := 1 To Len(aDef)
			If aDef[nI][1] == "STATUS"
				aAdd(aRow, F21606Txt())
				Loop
			EndIf
			nPos := E3MON->(FieldPos(aDef[nI][1]))
			xVal := IIf(nPos > 0, E3MON->(FieldGet(nPos)), "")
			Do Case
				Case ValType(xVal) == "D"
					xVal := IIf(Empty(xVal), "", DToC(xVal))
				Case ValType(xVal) == "N"
					// numero fica numero (Valor)
				Otherwise
					xVal := AllTrim(cValToChar(xVal))
			EndCase
			aAdd(aRow, xVal)
		Next nI
		aAdd(aLin, aRow)
		E3MON->(dbSkip())
	EndDo
	If nRec > 0
		E3MON->(dbGoTo(nRec))
	EndIf
	RestArea(aArea)

Return {aCab, aLin, aTip}

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606FTx
Texto do filtro da consulta atual, para o cabecalho da exportacao.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param aF, array, filtro (F21606Flt)
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606FTx(aF)
	Local aTip := {"Claim", "Garantia", "Reembolso", "Repatriamento"}
	Local aTxt := {}
	Local cTxt := ""
	Local nI := 0

	Default aF := {}

	If Len(aF) < 13
		Return "consulta sem filtro registrado"
	EndIf
	If !Empty(aF[4]) .Or. !Empty(aF[5])
		aAdd(aTxt, "Emissao " + IIf(Empty(aF[4]), "...", DToC(aF[4])) + " a " + IIf(Empty(aF[5]), "...", DToC(aF[5])))
	EndIf
	If !Empty(aF[6]) .Or. !Empty(aF[7])
		aAdd(aTxt, "Vencimento " + IIf(Empty(aF[6]), "...", DToC(aF[6])) + " a " + IIf(Empty(aF[7]), "...", DToC(aF[7])))
	EndIf
	If !Empty(aF[8])
		aAdd(aTxt, "PO/PI: " + F21606Lst(aF[8]))
	EndIf
	If !Empty(aF[9])
		aAdd(aTxt, "Embarque: " + F21606Lst(aF[9]))
	EndIf
	If !Empty(aF[10])
		aAdd(aTxt, "Invoice: " + F21606Lst(aF[10]))
	EndIf
	aAdd(aTxt, "Liquidados/Baixados: " + IIf(aF[11], "Sim", "Nao"))
	aAdd(aTxt, "Contas a Pagar: " + IIf(aF[12], "Sim", "Nao"))
	aAdd(aTxt, "Contas a Receber: " + IIf(aF[13], "Sim", "Nao"))
	// chamado 001050
	If Len(aF) >= 21
		For nI := 15 To 18
			If aF[nI]
				cTxt += IIf(Empty(cTxt), "", ", ") + aTip[nI - 14]
			EndIf
		Next nI
		If !Empty(cTxt)
			aAdd(aTxt, "Tipo de processo: " + cTxt)
		EndIf
		If !Empty(aF[19])
			aAdd(aTxt, "Referência: " + aF[19])
		EndIf
		If !Empty(aF[20])
			aAdd(aTxt, "Claim Number: " + aF[20])
		EndIf
		If !Empty(aF[21])
			aAdd(aTxt, "NF Reembolso: " + aF[21])
		EndIf
		cTxt := ""
		For nI := 1 To Len(aF[14])
			cTxt += IIf(nI > 1, ", ", "") + AllTrim(aF[14][nI])
		Next nI
		aAdd(aTxt, "Filiais: " + cTxt)
		cTxt := ""
	EndIf

	For nI := 1 To Len(aTxt)
		cTxt += IIf(nI > 1, " | ", "") + aTxt[nI]
	Next nI

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Lst
Lista digitada no filtro (quebras de linha e ;) em uma linha so.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cLista, character, texto do filtro
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606Lst(cLista)
	Local cTxt := AllTrim(cValToChar(cLista))

	cTxt := StrTran(cTxt, Chr(13) + Chr(10), ", ")
	cTxt := StrTran(cTxt, Chr(13), ", ")
	cTxt := StrTran(cTxt, Chr(10), ", ")
	cTxt := StrTran(cTxt, ";", ", ")

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606DSv
Pasta do servidor para os arquivos temporarios da exportacao.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606DSv()
Return IIf(ExistDir("\spool"), "\spool\", "\system\")

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Xls
Gera a planilha no servidor: .xlsx (FWMsExcelXlsx); se o servidor nao
gerar .xlsx, gera o XML do Excel (FWMsExcelEx, abre no Excel).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param aDad, array, {aCab, aLin, aTip} (F21606Dad)
@param cBase, character, nome do arquivo sem extensao
@param cFlt, character, texto do filtro
@return character, arquivo no servidor ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21606Xls(aDad, cBase, cFlt)
	Local cDir := F21606DSv()
	Local cArq := ""
	Local lOk := .F.
	Local oXls := Nil
	Local bErro := Nil

	bErro := ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence
		cArq := cDir + cBase + ".xlsx"
		oXls := FWMsExcelXlsx():New()
		F21606XMo(oXls, aDad, cFlt)
		oXls:Activate()
		oXls:GetXMLFile(cArq)
		oXls:DeActivate()
		lOk := File(cArq)
	Recover
		lOk := .F.
	End Sequence
	ErrorBlock(bErro)

	If !lOk
		bErro := ErrorBlock({|oErr| Break(oErr)})
		Begin Sequence
			cArq := cDir + cBase + ".xml"
			oXls := FWMsExcelEx():New()
			F21606XMo(oXls, aDad, cFlt)
			oXls:Activate()
			oXls:GetXMLFile(cArq)
			oXls:DeActivate()
			lOk := File(cArq)
		Recover
			lOk := .F.
		End Sequence
		ErrorBlock(bErro)
	EndIf

	If !lOk
		MsgAlert("Nao foi possivel gerar a planilha Excel no servidor." + CRLF + ;
			"Tente novamente; se persistir, avise o suporte (geracao de planilha no servidor).", "EIC03 - Exportar")
		Return ""
	EndIf

Return cArq

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606XMo
Monta as abas da planilha: Rastros (as colunas da grade, com a Legenda
em texto) e Filtro (filtro da consulta, usuario, data e quantidade).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param oXls, object, FWMsExcelXlsx ou FWMsExcelEx
@param aDad, array, {aCab, aLin, aTip}
@param cFlt, character, texto do filtro
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606XMo(oXls, aDad, cFlt)
	Local cAba := "Rastros"
	Local cTab := "Monitor Financeiro Import - " + cValToChar(Len(aDad[2])) + " registros"
	Local cAbF := "Filtro"
	Local cTbF := "Filtro da consulta"
	Local aTot := {}
	Local aRow := {}
	Local nMoe := 0
	Local nVal := 0
	Local nJ := 0
	Local nI := 0

	oXls:AddWorkSheet(cAba)
	oXls:AddTable(cAba, cTab)
	For nI := 1 To Len(aDad[1])
		If aDad[3][nI] == "N"
			oXls:AddColumn(cAba, cTab, aDad[1][nI], 3, 2, .F.)
		Else
			oXls:AddColumn(cAba, cTab, aDad[1][nI], 1, 1, .F.)
		EndIf
	Next nI
	For nI := 1 To Len(aDad[2])
		oXls:AddRow(cAba, cTab, aDad[2][nI])
	Next nI

	// chamado 001050: os quatro totais do rodape, por moeda, logo abaixo dos registros (na mesma tabela: uma
	// segunda tabela na aba apaga o cabecalho das colunas)
	nMoe := aScan(aDad[1], {|x| x == "Moeda"})
	nVal := aScan(aDad[1], {|x| x == "Valor"})
	For nI := 1 To Len(aTotMon)
		aTot := IIf(Len(aTotMon[nI]) == 0, {{"", 0}}, aTotMon[nI])
		For nJ := 1 To Len(aTot)
			aRow := Array(Len(aDad[1]))
			aFill(aRow, "")
			aRow[1] := F21606TTi(nI)
			aRow[nMoe] := aTot[nJ][1]
			aRow[nVal] := aTot[nJ][2]
			oXls:AddRow(cAba, cTab, aRow)
		Next nJ
	Next nI

	oXls:AddWorkSheet(cAbF)
	oXls:AddTable(cAbF, cTbF)
	oXls:AddColumn(cAbF, cTbF, "Item", 1, 1, .F.)
	oXls:AddColumn(cAbF, cTbF, "Valor", 1, 1, .F.)
	oXls:AddRow(cAbF, cTbF, {"Rotina", "Monitor Financeiro Import (EIC03)"})
	oXls:AddRow(cAbF, cTbF, {"Filtro", cFlt})
	oXls:AddRow(cAbF, cTbF, {"Registros", cValToChar(Len(aDad[2]))})
	oXls:AddRow(cAbF, cTbF, {"Gerado em", DToC(Date()) + " " + Time()})
	oXls:AddRow(cAbF, cTbF, {"Usuario", AllTrim(RetCodUsr()) + " - " + AllTrim(UsrRetName(RetCodUsr()))})
	oXls:AddRow(cAbF, cTbF, {"Filial logada", cFilAnt})

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606PdW
Larguras das colunas do PDF (pontos), na ordem do cabecalho recebido.
Cada titulo tem a sua largura-base; as colunas que passam de 800 pontos
(A4 paisagem) encolhem na mesma proporcao, menos o Valor.

@type static function
@author Joni
@since 09/12/2026
@version 1.0.0
@param aCab, array, titulos da exportacao (F21606Dad)
@return array, largura de cada coluna (soma 800)
/*/
//-------------------------------------------------------------------
Static Function F21606PdW(aCab)
	Local aTit := {"Legenda", "Status", "Origem", "Vinculações", "Filial", "Forn/Cliente", "Loja", "Razao Social", "PO/PI", "Embarque", "Invoice", "Prefixo", "Titulo", "Parcela", "Tipo", "Moeda", "Valor", "Emissao", "Vencimento", "Dt Baixa", "Usuario", "Data", "Hora", "Chavear", "Classifica", "Referência", "Claim Number", "NF Reembolso", "Série NF Reembolso"}
	Local aBas := {48, 78, 46, 44, 38, 28, 16, 44, 34, 34, 34, 18, 36, 16, 18, 22, 42, 33, 33, 33, 26, 33, 22, 24, 40, 36, 34, 30, 16}
	Local aLar := {}
	Local nI := 0
	Local nPos := 0
	Local nTot := 0
	Local nVal := 0
	Local nFat := 1
	Local nSom := 0

	For nI := 1 To Len(aCab)
		nPos := aScan(aTit, aCab[nI])
		aAdd(aLar, IIf(nPos > 0, aBas[nPos], 30))
		nTot += aLar[nI]
		If aCab[nI] == "Valor"
			nVal := aLar[nI]
		EndIf
	Next nI
	If nTot > 800 .And. nTot - nVal > 0
		nFat := (800 - nVal) / (nTot - nVal)
		For nI := 1 To Len(aLar)
			If aCab[nI] <> "Valor"
				aLar[nI] := Int(aLar[nI] * nFat)
			EndIf
		Next nI
	EndIf
	For nI := 1 To Len(aLar)
		nSom += aLar[nI]
	Next nI
	// sobra do arredondamento vai para a ultima coluna
	aLar[Len(aLar)] += 800 - nSom

Return aLar

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Pdf
Gera o PDF no servidor (FWMSPrinter, A4 paisagem): cabecalho com o
filtro, as colunas da grade com a Legenda em texto e numero de pagina.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param aDad, array, {aCab, aLin, aTip} (F21606Dad)
@param cBase, character, nome do arquivo sem extensao
@param cFlt, character, texto do filtro
@return character, arquivo no servidor ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21606Pdf(aDad, cBase, cFlt)
	Local cDir := F21606DSv()
	Local cArq := cDir + cBase + ".pdf"
	Local oPrn := Nil
	Local oFTit := TFont():New("Arial", , -11, , .T., , , , , .F., .F.)
	Local oFCab := TFont():New("Arial", , -6, , .T., , , , , .F., .F.)
	Local oFDad := TFont():New("Arial", , -6, , .F., , , , , .F., .F.)
	// larguras (pontos) de cada coluna, na ordem de aCab (calculadas abaixo; soma 800 = A4 paisagem, margem 21)
	Local aLar := {}
	// titulos curtos onde a coluna e estreita (a planilha leva os titulos da grade)
	Local aTitP := {}
	Local aTx := {}
	Local aCel := {}
	Local aAlt := {}
	Local aPgI := {}
	Local nAltR := 0
	Local nColI := 21
	Local nColF := 821
	Local nLinF := 565
	Local nLinD := 82
	Local nL := 0
	Local nPags := 0
	Local nLin := 0
	Local nPag := 0
	Local nI := 0
	Local nJ := 0
	Local nCol := 0
	Local nTot := Len(aDad[2])
	Local cRod := ""
	Local aFlt := F21606Qbr("Filtro: " + cFlt, 796, 2)
	Local lPgTot := .F.
	Local lOk := .F.
	Local bErro := Nil

	// chamado 001050: larguras-base por titulo (pontos); as colunas novas (Referencia, Claim Number, NF e Serie do
	// Reembolso, Classifica) tomam espaco das outras, que encolhem na mesma proporcao; o Valor mantem a largura
	aLar := F21606PdW(aDad[1])

	cRod := "Gerado em " + DToC(Date()) + " " + Time() + " por " + AllTrim(RetCodUsr()) + " - " + ;
		AllTrim(UsrRetName(RetCodUsr())) + ", filial " + cFilAnt + "."
	aTitP := aClone(aDad[1])
	For nI := 1 To Len(aTitP)
		Do Case
			Case aTitP[nI] == "Forn/Cliente"
				aTitP[nI] := "Forn/Cli"
			Case aTitP[nI] == "Prefixo"
				aTitP[nI] := "Pref."
			Case aTitP[nI] == "Parcela"
				aTitP[nI] := "Parc."
			Case aTitP[nI] == "Vencimento"
				aTitP[nI] := "Vencto."
			Case aTitP[nI] == "Série NF Reembolso"
				aTitP[nI] := "Série NF"
			Case aTitP[nI] == "NF Reembolso"
				aTitP[nI] := "NF Reemb."
		EndCase
	Next nI
	// quebra de cada celula (ate 3 linhas) e altura de cada registro; depois as paginas (para o "Pagina n de N")
	For nI := 1 To nTot
		aTx := {}
		nAltR := 1
		For nJ := 1 To Len(aDad[1])
			If aDad[3][nJ] == "N"
				aAdd(aTx, {AllTrim(Transform(aDad[2][nI][nJ], "@E 99,999,999,999.99"))})
			Else
				aAdd(aTx, F21606Qbr(aDad[2][nI][nJ], aLar[nJ] - 3, 3))
			EndIf
			nAltR := Max(nAltR, Len(aTx[nJ]))
		Next nJ
		aAdd(aCel, aTx)
		aAdd(aAlt, 2 + 7 * nAltR)
	Next nI
	nLin := nLinF + 1
	For nI := 1 To nTot
		If nLin + aAlt[nI] > nLinF
			nPags++
			aAdd(aPgI, nI)
			nLin := nLinD
		EndIf
		nLin += aAlt[nI]
	Next nI
	// chamado 001050: os totais vao depois do ultimo registro; sem espaco, numa pagina so deles
	lPgTot := nLin + 40 > nLinF
	If lPgTot
		nPags++
	EndIf

	bErro := ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence
		If File(cArq)
			FErase(cArq)
		EndIf
		// 6 = IMP_PDF; gerado no servidor (lServer), sem tela de configuracao e sem abrir o visualizador
		oPrn := FWMSPrinter():New(cBase, 6, .F., cDir, .T., , , , .T., , , .F.)
		oPrn:SetResolution(72)
		oPrn:SetLandscape()
		oPrn:SetPaperSize(9)		// 9 = A4
		oPrn:SetMargin(0, 0, 0, 0)
		oPrn:cPathPDF := cDir

		For nI := 1 To nTot
			If aScan(aPgI, nI) > 0
				If nPag > 0
					oPrn:EndPage()
				EndIf
				nPag++
				oPrn:StartPage()
				oPrn:SayAlign(18, nColI, "Monitor Financeiro Import - Rastros", oFTit, 500, 14, 0, 0, 0)
				oPrn:SayAlign(18, nColF - 200, "Página " + cValToChar(nPag) + " de " + cValToChar(nPags), oFDad, 200, 10, 0, 1, 0)
				For nL := 1 To Len(aFlt)
					oPrn:SayAlign(34 + 8 * (nL - 1), nColI, aFlt[nL], oFDad, nColF - nColI, 8, 0, 0, 0)
				Next nL
				oPrn:SayAlign(50, nColI, cValToChar(nTot) + " registros. " + cRod, oFDad, nColF - nColI, 8, 0, 0, 0)
				nLin := 64
				oPrn:Line(nLin, nColI, nLin, nColF)
				nCol := nColI
				For nJ := 1 To Len(aTitP)
					oPrn:SayAlign(nLin + 4, nCol + 1, F21606Cor(aTitP[nJ], aLar[nJ] - 2), oFCab, aLar[nJ] - 2, 9, 0, IIf(aDad[3][nJ] == "N", 1, 0), 0)
					nCol += aLar[nJ]
				Next nJ
				nLin := nLinD - 2
				oPrn:Line(nLin, nColI, nLin, nColF)
			EndIf
			// ate tres linhas por celula; a quebra e calculada antes (o SayAlign nao quebra e omite a palavra que nao cabe)
			nCol := nColI
			For nJ := 1 To Len(aDad[1])
				For nL := 1 To Len(aCel[nI][nJ])
					oPrn:SayAlign(nLin + 1 + 7 * (nL - 1), nCol + 1, aCel[nI][nJ][nL], oFDad, aLar[nJ] - 2, 8, 0, IIf(aDad[3][nJ] == "N", 1, 0), 0)
				Next nL
				nCol += aLar[nJ]
			Next nJ
			nLin += aAlt[nI]
			oPrn:Line(nLin, nColI, nLin, nColF, RGB(200, 200, 200))
		Next nI
		If lPgTot
			oPrn:EndPage()
			oPrn:StartPage()
			oPrn:SayAlign(18, nColI, "Monitor Financeiro Import - Totais", oFTit, 500, 14, 0, 0, 0)
			oPrn:SayAlign(18, nColF - 200, "Página " + cValToChar(nPags) + " de " + cValToChar(nPags), oFDad, 200, 10, 0, 1, 0)
			nLin := 34
		EndIf
		For nI := 1 To Len(aTotMon)
			oPrn:SayAlign(nLin + 8 * (nI - 1) + 4, nColI, F21606TTi(nI) + ": " + F21606TTx(nI), oFCab, nColF - nColI, 8, 0, 0, 0)
		Next nI
		oPrn:EndPage()
		oPrn:Print()
		lOk := .T.
	Recover
		lOk := .F.
	End Sequence
	ErrorBlock(bErro)

	If lOk
		// o PDF sai do spool para a pasta do servidor; espera ate 20 segundos
		lOk := .F.
		For nI := 1 To 40
			If File(cArq)
				lOk := .T.
				Exit
			EndIf
			Sleep(500)
		Next nI
	EndIf
	If ValType(oPrn) == "O"
		FreeObj(oPrn)
	EndIf

	If !lOk
		MsgAlert("Nao foi possivel gerar o PDF no servidor." + CRLF + ;
			"Tente novamente; se persistir, avise o suporte (geracao de PDF no servidor).", "EIC03 - Exportar")
		Return ""
	EndIf

Return cArq

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Qbr
Quebra o texto da celula do PDF em linhas que cabem na largura (pontos),
pela largura estimada de cada letra na Arial 6. O que nao couber na
ultima linha permitida e cortado.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cTxt, character, texto
@param nLarg, numeric, largura util da coluna em pontos
@param nMax, numeric, numero maximo de linhas
@return array, linhas (ao menos uma)
/*/
//-------------------------------------------------------------------
Static Function F21606Qbr(cTxt, nLarg, nMax)
	Local aLin := {""}
	Local aPal := {}
	Local nI := 0
	Local nL := 1
	Local cTent := ""
	Local cPart := ""

	Default nMax := 2

	cTxt := AllTrim(cValToChar(cTxt))
	If F21606Wid(cTxt) <= nLarg
		aLin[1] := cTxt
		Return aLin
	EndIf
	aPal := StrTokArr(cTxt, " ")
	nI := 1
	While nI <= Len(aPal)
		cTent := IIf(Empty(aLin[nL]), aPal[nI], aLin[nL] + " " + aPal[nI])
		Do Case
			Case F21606Wid(cTent) <= nLarg
				aLin[nL] := cTent
				nI++
			Case nL < nMax .And. !Empty(aLin[nL])
				// a palavra vai para a linha seguinte
				nL++
				aAdd(aLin, "")
			Case nL < nMax
				// palavra maior que a coluna (ex.: invoice): parte nesta linha, o resto na seguinte
				cPart := F21606Cor(aPal[nI], nLarg)
				aLin[nL] := cPart
				aPal[nI] := SubStr(aPal[nI], Len(cPart) + 1)
				nL++
				aAdd(aLin, "")
			Otherwise
				aLin[nL] := F21606Cor(cTent, nLarg)
				Exit
		EndCase
	EndDo
	If Len(aLin) > 1 .And. Empty(aLin[Len(aLin)])
		aSize(aLin, Len(aLin) - 1)
	EndIf

Return aLin

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Cor
Corta o texto na largura (pontos) estimada.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cTxt, character, texto
@param nLarg, numeric, largura em pontos
@return character
/*/
//-------------------------------------------------------------------
Static Function F21606Cor(cTxt, nLarg)
	Do While Len(cTxt) > 1 .And. F21606Wid(cTxt) > nLarg
		cTxt := Left(cTxt, Len(cTxt) - 1)
	EndDo
Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Wid
Largura estimada (pontos) do texto na Arial 6: maiusculas e numeros
mais largos, minusculas, espaco e pontuacao mais estreitos (com folga).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cTxt, character, texto
@return numeric
/*/
//-------------------------------------------------------------------
Static Function F21606Wid(cTxt)
	Local nLar := 0
	Local nI := 0
	Local cC := ""

	For nI := 1 To Len(cTxt)
		cC := SubStr(cTxt, nI, 1)
		Do Case
			Case cC $ "MW"
				nLar += 5.2
			Case cC == "I"
				nLar += 1.9
			Case IsUpper(cC)
				nLar += 4.2
			Case IsDigit(cC)
				nLar += 3.3
			Case cC $ "mw"
				nLar += 4.9
			Case cC $ "ijl.,:;|!'"
				nLar += 1.5
			Case cC $ " /-()"
				nLar += 1.8
			Case cC $ "ftr"
				nLar += 2.1
			Otherwise
				nLar += 3.4
		EndCase
	Next nI

Return nLar

//-------------------------------------------------------------------
/*/{Protheus.doc} F21606Cpy
Entrega os arquivos gerados ao usuario e apaga os temporarios do
servidor: no navegador (webapp) o arquivo vai para os downloads; no
SmartClient o usuario escolhe a pasta.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param aArqs, array, arquivos no servidor
@param nTot, numeric, quantidade de registros exportados
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21606Cpy(aArqs, nTot)
	Local cDirLoc := ""
	Local cNomes := ""
	Local cNome := ""
	Local lWeb := GetRemoteType() == 5
	Local lOk := .T.
	Local xRet := Nil
	Local nI := 0
	Local bErro := Nil

	If !lWeb
		cDirLoc := cGetFile("Todos os arquivos|*.*", "Pasta para salvar a exportacao", 1, "C:\", .F., ;
			GETF_LOCALHARD + GETF_NETWORKDRIVE + GETF_RETDIRECTORY, .F.)
	EndIf

	For nI := 1 To Len(aArqs)
		cNome := SubStr(aArqs[nI], RAt("\", aArqs[nI]) + 1)
		If !lWeb .And. Empty(cDirLoc)
			Exit
		EndIf
		bErro := ErrorBlock({|oErr| Break(oErr)})
		Begin Sequence
			If lWeb
				xRet := CpyS2TW(aArqs[nI], .T.)
				lOk := lOk .And. IIf(ValType(xRet) == "N", xRet == 0, IIf(ValType(xRet) == "L", xRet, .T.))
			Else
				lOk := lOk .And. CpyS2T(aArqs[nI], cDirLoc)
			EndIf
		Recover
			lOk := .F.
		End Sequence
		ErrorBlock(bErro)
		cNomes += CRLF + cNome
	Next nI

	For nI := 1 To Len(aArqs)
		If File(aArqs[nI])
			FErase(aArqs[nI])
		EndIf
	Next nI

	If !lWeb .And. Empty(cDirLoc)
		Return NIL		// desistiu de escolher a pasta
	EndIf
	If !lOk
		MsgAlert("Nao foi possivel copiar a exportacao para a sua maquina." + CRLF + ;
			"No navegador, confira se o download nao foi bloqueado; no SmartClient, confira a pasta escolhida.", "EIC03 - Exportar")
		Return NIL
	EndIf
	If lWeb
		FWAlertSuccess(cValToChar(nTot) + " registros exportados. Arquivo(s) enviado(s) para download pelo navegador (pasta de downloads):" + cNomes, "EIC03 - Exportar")
	Else
		FWAlertSuccess(cValToChar(nTot) + " registros exportados em " + cDirLoc + ":" + cNomes, "EIC03 - Exportar")
	EndIf

Return NIL
