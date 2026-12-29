#Include "Totvs.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0166701
Programa desenvolvido para realizar filtro avançado no Funções 
Contas a Pagar
@type function
@author Edson Bella - TOTVS
@since 11/03/2025
@version 2.0
/*/
//-----------------------------------------------------------------------------
User Function F0166701()
	//--- Declaração de Variáveis ---
	Local aArea    As Array
	Local aPergs   As Array
	Local aRet         := {}

	//--- Inicialização de Variáveis ---
	aArea    := FWGetArea()
	aPergs   := {}

    Private xPar1    As Character
	Private _aParInf 	:= {}
	Private cProFilFil	:= ""
	Private c1Avancado  := ""
	Private c1CpAvanc   := ""
	Private c2Avancado  := ""
	Private c2CpAvanc   := ""
	Private c3Avancado  := ""
	Private c3CpAvanc   := ""
	Private c4Avancado  := ""
	Private c4CpAvanc   := ""
	Private c5Avancado  := ""
	Private c5CpAvanc   := ""
	Private c6Avancado  := ""
	Private c6CpAvanc   := ""
    Private cFiltro
    
	//Adicionando os parametros do ParamBox
	aAdd(aPergs, {3,"Filtro Avançado 1:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 2:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 3:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 4:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 5:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 6:", 2, {"Sim","Não"},80,"",.F.})

	If ParamBox(aPergs, "Informe os parametros", @aRet , , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
		fPopula()
	EndIf

	FWRestArea(aArea)

Return cFiltro
//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPopula
Executa a query SQL apropriada com base na seleção do usuário e popula a
tabela temporária usada no browse.
@author Edson Bella - TOTVS
@since 03/12/2025
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fPopula()
	//--- Declaração de Variáveis ---
	Local cFiltroFil As Character

	cFiltroFil	:= "1=1"

	_aParInf := { 2,MV_PAR01,MV_PAR02,MV_PAR03,MV_PAR04,MV_PAR05,MV_PAR06}
	u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("CAOA_PROR3",.F.,"000022"), 0) // 0 = _aparinf preenchido
	cFiltro := cFiltroFil+U_ExecFilAvanc( .f.)//------------ FILTRO AVANCADO ------------

Return
