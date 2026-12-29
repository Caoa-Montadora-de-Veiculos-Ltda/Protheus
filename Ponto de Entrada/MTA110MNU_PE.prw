#INCLUDE "rwmake.ch"
#INCLUDE "PROTHEUS.CH"
/* 
=====================================================================================
Programa.:              MTA110MNU
Autor....:              Deivys Joenck	
Data.....:              22/11/18 
Descricao / Objetivo:   utilizado para adicionar botões ao Menu Principal através 
						do array aRotina
Doc. Origem:            
Solicitante:            Compras
Uso......:              Caoa Montadora de Veiculos
Obs......:
=====================================================================================
Histórico de Alterações:

** 28/02/2019 - Cristiam Rossi - TOTVS
As funções estão no fonte DWCXCMP.PRW

** 18/07/2019 - CAOA - Evandro A Mariano dos Santos 
Adicionado Botão "Audit.Doc.CAOA", {|| U_ZCOMF001("SC")} 

** 04/01/2022 - CAOA - Sandro Ferreira 
Adicionado Botão "Importação SC Protheus"     , {|| U_ZCOMF43("SC" )}
Adicionado Botão "Recusa de SC"               , {|| U_ZCOMF32("SC" )}
Adicionado Botão "Estorno da Recusa"          , {|| U_ZCOMF33("SC" )}
Adicionado Botão "Consulta Recusa"            , {|| U_ZCOMF42("SC" )} 
=====================================================================================
*/ 
User Function MTA110MNU()

	Local aRotSC      := AClone(aRotina) //Ajuste referente ao GAP097
	Local nx          := 0
	Local cQuery      := ""
	Local lSolicit    := .F.

	If !IsBlind()
		cQuery := "SELECT COUNT(0) SOLIC "
		cQuery += " FROM " + RetSQLName("SAI")
		cQuery += " WHERE AI_FILIAL = ? AND "
		cQuery +=       " AI_USER = ? AND "
		cQuery +=       " D_E_L_E_T_ = ?"

		lSolicit := MpSysExecScalar(cQuery, "SOLIC", {FwXFilial("SAI"), RetCodUsr(), " "}) > 0

		aRotina := {}
		For nx := 1 To Len(aRotSC)
			If !Upper(AllTrim(aRotSC[nx,2])) $ "A110INCLUI/A110ALTERA/A110DELETA/A110COPIA/A110CANCELA" .Or. lSolicit
				AAdd(aRotina,aRotSC[nx])
			EndIf
		Next nx
	EndIf

	AAdd(aRotina, {'Trilha Alterações',			"U_HISTSC1",												0,	2,	0,	Nil})	
	aAdd(aRotina, {'Gerar C.Parceria',			"U_GERCPAR", 												0,  2,  0,  nil})	
	AAdd(aRotina, {'*Audit Trail',				"U_ZGENAUDIT('SC1', SC1->(RECNO()))",						0,	2,	0,	Nil})	
	AAdd(aRotina, {'Importação CSV',			"U_IMPCSV",													0,	3,	0,	Nil})
	AAdd(aRotina, {'Impressão SC EIC',			"U_RELIMPSC",												0,	2,	0,	Nil})
	AAdd(aRotina, {'Importação SC Protheus',	"U_ZCOMF043",												0,	3,	0,	Nil})
	AAdd(aRotina, {'Recusa  de SC',				"U_ZCOMF032",												0,	3,	0,	Nil})
	AAdd(aRotina, {'Estorno da Recusa',			"U_ZCOMF033",												0,	2,	0,	Nil})
	//AAdd(aRotina, {'Consulta Recusa',			"U_ZCOMF042",												0,	2,	0,	Nil})
	AAdd(aRotina, {'Histórico SC ',				{|| U_ZHIST032(SC1->C1_NUM, SC1->C1_ITEM, SC1->C1_FILIAL)},	0,	2,	0,	Nil})

	//18/07/2019 - CAOA - Evandro A Mariano dos Santos - Adicionado Botão
	If FindFunction("U_ZCOMF001")
		AAdd(aRotina, {"Audit.Doc.CAOA", {|| U_ZCOMF001("SC")}, 0, 0})
	EndIf

Return Nil
