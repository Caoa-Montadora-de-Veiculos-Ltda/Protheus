#include 'Protheus.ch'
//-----------------------------------------------------------------------------
/*/{Protheus.doc} F450FIL1
Programa desenvolvido para realizar filtro avançado na compensação - Contas a pagar
@type function
@author Edson Bella - TOTVS
@since 07/01/2025
@version 2.0
/*/
//-----------------------------------------------------------------------------
User Function F450FIL1()
    Private cFiltro	:= ""

	//Chamado 000577 - Retirar tela de filtro avançado na rotina
	// de troca/placa compensação CAZ02
	If FWIsInCallStack("U_CAZ02X")
		Return cFiltro
	EndIf

	F050002() // Função para filtrar titulos do contas a pagar/receber

Return cFiltro

Static Function F050002()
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

    
	//Adicionando os parametros do ParamBox
	aAdd(aPergs, {3,"Filtro Avançado à Pagar:", 2, {"Sim","Não"},80,"",.F.})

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

	cFiltroFil	:= " AND 1=1"

	_aParInf := { 2,MV_PAR01}
	u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("CAOA_PRE3C",.F.,"000022"), 0) // 0 = _aparinf preenchido
	cFiltro := cFiltroFil+U_ExecFilAvanc( .f.)//------------ FILTRO AVANCADO ------------
   //
Return




