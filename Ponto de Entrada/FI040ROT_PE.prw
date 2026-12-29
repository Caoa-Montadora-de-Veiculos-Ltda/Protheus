#INCLUDE "PROTHEUS.CH"
#Include "PRTopDef.ch"
#Include "FWMVCDef.ch"
//------------------------------------------------------------------
/*/{Protheus.doc} FI040ROT
    O ponto de entrada FI040ROT permite incluir novos itens no menu aRotina.
	O novo item será incluso na rotina de Contas a Receber
	e também na rotina de Funções a Receber no botão referente ao Ctas. a Receber.

	Importante ressaltar que o ponto de entrada deve ser utilizado para inclusão
	de novos item e não para alterar as posições do menu original,
	pois esta deve ser mantida mesmo após um novo item ser adicionado.
@author     Claudio Guidi
@since 		08/04/2025
@version 	1.0
@type 		User function
@history 03/11/2026, Saulo Colpa, Gera CP transferida para o fonte F0192701 (ocorrência 000927)
@history 03/12/2026, Joni (TOTVS), Chamado 001027 (ID248/MIT044): Transferência de Aprovador e Histórico de Transferências (fonte F0124801)
@history 04/12/2026, Joni (TOTVS), Chamado 001041 (MIT031 GAP227): opções renomeadas para Baixa em Massa/Lote CAOA
/*/
//-------------------------------------------------------------------
User Function FI040ROT()
	Local aRotRet	:= AClone(PARAMIXB)
	Local aBotPro	:=	{}
	Local _lUsrCan  := RetCodUsr() $ AllTrim(SuperGetMv("CAOA_PRE1A",.F.,"002351|002311"))

	AADD(aRotRet, {"Gera CP"				, "u_xGerCP()"	, 0, 4})
	AAdd(aRotRet, {"Consulta Movimentos"	, "U_MovCaoCR", 0, 2})
	aAdd(aRotRet, {"Compensar CP"			, "FINA450", 0, 7})

	aAdd(aBotPro, {'Bloq/Desbloq ou Outros Campos'		,"U_EVSCAMPO()"     , 0 , 3 })
	aAdd(aBotPro, {'Prorrogação ou Antecipação'			,"U_EVSPRORR()"     , 0 , 3 })
	aAdd(aBotPro, {"Alteração de Carteira"				,"U_EvsCAmpo(5)"	, 0 , 3 } )
	If _lUsrCan
		aAdd(aBotPro, {'Dt.Limite de Prorrog/Antecip'	,"U_ParProrr"       , 0 , 3 })
	EndIF

	aAdd(aRotRet, {"ALTERAÇÃO EM MASSA"	, aBotPro	, 0 , 0 })
	aAdd(aRotRet, {"*Audit Trail"		, "U_ZGENAUDIT('SE1', SE1->(RECNO()))", 0, 2 })
	aAdd(aRotRet, {"Boletos - CAOA", "U_MULTIBOL()", 0, 6, 0, .F.})
	aAdd(aRotRet, {"Baixa em Massa/Lote CAOA"		, "U_F0143201", 0, 7}) //Chamado 001041 (GAP227)
	aAdd(aRotRet, {"Canc. Baixa em Massa/Lote CAOA"	, "U_F0171501", 0, 7}) //Chamado 001041 (GAP227)
	//Chamado 001027 (MIT044): transferência pontual de aprovador do WF de títulos manuais
	aAdd(aRotRet, {"Transferência de Aprovador"	, "U_F0124801('SE1',1)", 0, 2})
	aAdd(aRotRet, {"Histórico de Transferências"	, "U_F0124801('SE1',2)", 0, 2})

Return aRotRet

/*/{Protheus.doc} xGerCP
Geração de contas a pagar a partir do título a receber posicionado.
Mantida com o nome original por ser referenciada no menu; a rotina está no fonte F0192701.
@type function
@version 1212510
@author Saulo Colpa
@since 03/11/2026
@return Nil
/*/
User Function xGerCP()

	If FindFunction( "U_F0192701" )
		U_F0192701()
	Else
		Help( NIL, NIL, "XGERCP", NIL, "Rotina de geração de contas a pagar não disponível.", 1, 0, NIL, NIL, NIL, NIL, .F., { "Verifique se o fonte F0192701 está compilado no repositório." } )
	EndIf

Return Nil
