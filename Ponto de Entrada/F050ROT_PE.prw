#include "totvs.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F050ROT
Ponto de entrada que permite modificar os itens de menu do browse de seleção de títulos a pagar

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see https://tdn.totvs.com/pages/releaseview.action?pageId=515670644 
@history 04/03/2026	,Plinio Ribeiro	,Ajuste no SubMenu Alteracoes em Massa
@history 13/11/2026	,Saulo Colpa	,Gera CR transferida para o fonte F0192701 (ocorrência 000927)
@history 03/12/2026	,Joni (TOTVS)	,Chamado 001027 (ID248/MIT044): Transferência de Aprovador e Histórico de Transferências (fonte F0124801)
@history 09/12/2026	,Joni (TOTVS)	,Chamado 001042: Incluir pelo U_F0119910 (PA sem movimento bancário nasce só com o IRRF; PCC no pagamento)
/*/

User Function F050ROT()

	Local aRotina   := ParamIxb
	Local aOperac2  := {} // Criando o submenu "Operações"
	Local aArea     := FWGetArea()
    Local aSubRot   := {}
    Local aSubRot1  := {}
    Local aSubRot2  := {}	
	Local aOperac3 	:= {}
	Local aOperac4 	:= {}
	Local _lUsrCan	// Permite acessar menu especifico do contas a pagar
	Local nPosInc	:= 0

	//Chamado 001042: inclusão pelo U_F0119910 também nas Funções Contas a Pagar (FINA750 chama o FINA050 com este aRotina)
	nPosInc := aScan(aRotina, {|x| ValType(x[2]) == "C" .And. Upper(AllTrim(x[2])) == "FA050INCLU"})
	If nPosInc > 0 .And. FindFunction("U_F0119910")
		aRotina[nPosInc][2] := "U_F0119910"
	EndIf

	If FunName() == 'FINA050'

		_lUsrCan  := RetCodUsr() $ AllTrim(SuperGetMv("CAOA_PROR1",.F.,"002351|002311"))

		///Adiciona as Sub-Rotinas 
		aAdd(aSubRot  , {"Utilizar  Layout"                            , "U_UltLay()"     , 0, 1}) 
		aAdd(aSubRot  , {"Importar  Layout"                            , "U_ImpLay()"     , 0, 2})

		aAdd(aSubRot1 , {"Posição de fornecedores                     ", "FINR350()"      , 0, 1})
		aAdd(aSubRot1 , {"Títulos a pagar                             ", "FINR150()"      , 0, 2})
		aAdd(aSubRot1 , {"Títulos a pagar com retenção de impostos    ", "FINR855()"      , 0, 3})
		AADD(aSubRot1 , {"Gera CR"									   , "u_xGerCR()"     , 0, 5})

		aAdd(aSubRot2 , {"Posição de fornecedores                     ", "U_XXFINR150()"  , 0, 1})
		
		///Adiciona a Rotina no Menu com as Sub-Rotinas	
		aAdd(aRotina  , {"Consultas a pagar CAOA"                      , aSubRot          , 0, 1})
		aAdd(aRotina  , {"Relatórios default"                          , aSubRot1         , 0, 1})
		aAdd(aRotina  , {"Relatório especifico CAOA"                   , aSubRot2         , 0, 1})

		// Adicionando opções ao submenu "Operações"
		aAdd( aOperac2, {"Extração Registros s/ Cod Barras" ,"U_ZFIN003B", 0 , 4, 0, Nil } )
		aAdd( aOperac2, {"Processar Arquivo c/ Cod Barras"  ,"U_ZFIN003A", 0 , 4, 0, Nil } )

		aAdd( aOperac3, {"Natureza CAOA"			,"U_EvsCAmpo(1)", 0 , 4, 0, Nil } )
		aAdd( aOperac3, {"Bloqueio"					,"U_EvsCAmpo(2)", 0 , 4, 0, Nil } )
		aAdd( aOperac3, {"Desbloqueio"				,"U_EvsCAmpo(3)", 0 , 4, 0, Nil } )
		aAdd( aOperac3, {"Outros Campos"			,"U_EvsCAmpo(4)", 0 , 4, 0, Nil } )
		aAdd( aOperac3, {"Carga de Codigo de Barras",aOperac2       , 0 , 0, 0, Nil } )

		aAdd( aOperac4, {"Prorrogação ou Antecipação"		,"U_EvsProrr", 0 , 4, 0, Nil } )

		If _lUsrCan
			aAdd( aOperac4, {"Dt.Limite de Prorrog/Antecip"	,"U_ParProrr", 0 , 4, 0, Nil } )
		Endif
		
		aAdd( aOperac3, {"Alteração de Vencimento"			,aOperac4	 	, 0 , 0, 0, Nil } )
		aAdd( aOperac3, {"Altera Conta Bancaria Fornecedor" ,"U_EVSPORTT()" , 0 , 4, 0, NIL } )

		// Adicionando o submenu "Operações" ao menu principal
		aAdd(aRotina, {"Alterações em Massa"                , aOperac3   	, 0 , 0, 0, NIL } )
		aAdd(aRotina, {"Workflow E-mail p/ Fornecedor"      ,"U_ZFINF052"	, 0 , 4, 0, Nil } )
		//aAdd(aRotina, {"Gera dados bancarios PA"            ,"U_F0119901"	, 0 , 4, 0, Nil } ) // Chamado 000464 - Removido do menu
		aAdd(aRotina, {"*Audit Trail" 						,"U_ZGENAUDIT('SE2', SE2->(RECNO()))", 0 , 4, 0, Nil })
		//Chamado 001027 (MIT044): transferência pontual de aprovador do WF de títulos manuais
		aAdd(aRotina, {"Transferência de Aprovador"         ,"U_F0124801('SE2',1)", 0 , 2, 0, Nil })
		aAdd(aRotina, {"Histórico de Transferências"        ,"U_F0124801('SE2',2)", 0 , 2, 0, Nil })

	EndIf

	FWRestArea(aArea)

Return(aRotina)

/*/{Protheus.doc} xGerCR
Geração de contas a receber a partir do título a pagar posicionado.
Mantida com o nome original por ser referenciada no menu; a rotina está no fonte F0192701.
@type function
@version 1212510
@author Saulo Colpa
@since 13/11/2026
@return Nil
/*/
User Function xGerCR()

	If FindFunction( "U_F0192714" )
		U_F0192714()
	Else
		Help( NIL, NIL, "XGERCR", NIL, "Rotina de geração de contas a receber não disponível.", 1, 0, NIL, NIL, NIL, NIL, .F., { "Verifique se o fonte F0192701 está compilado no repositório." } )
	EndIf

Return Nil
