//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TopConn.ch"
#Include "TbiConn.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: FUNCAO RESPONSAVEL POR CADASTRO DE BL'S DA CARTA DE CREDITO (EICLC100)
*/

Static cTitulo := "BL's (Carta de Credito)"
Static cAliasMVC := "Z17"

User Function EIC08B()

	Local aArea   := FWGetArea()
	Local oBrowse
	//Local cFiltro
	Private aRotina := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	If Findfunction("EICLC100")
		cFiltro := " Z17_FILIAL = '"+SWC->WC_FILIAL+"' AND Z17_LC = '"+SWC->WC_LC_NUM+"' " 
		oBrowse:SetFilterDefault("@" + cFiltro)
	EndIf
	oBrowse:DisableDetails()

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)

Return Nil


Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Visualizar"    ACTION "VIEWDEF.EIC08B" OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir" 	     ACTION "VIEWDEF.EIC08B" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar" 	     ACTION "VIEWDEF.EIC08B" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"       ACTION "VIEWDEF.EIC08B" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Copiar"     	 ACTION "VIEWDEF.EIC08B" OPERATION 9 ACCESS 0

Return aRotina


Static Function ModelDef()
	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("EIC08BM", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("EIC08BMASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("EIC08BMASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({})

Return oModel


Static Function ViewDef()

	Local oModel := FWLoadModel("EIC08B")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_EIC08B", oStruct, "EIC08BMASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_EIC08B", "TELA")

	If Findfunction("EICLC100")
		oView:SetAfterViewActivate({|| fDadosSWC()})
	EndIf

Return oView


Static Function fDadosSWC()

	Local oModel := FWModelActive()
	Local cFilLC := SWC->WC_FILIAL
	Local cNumLC := SWC->WC_LC_NUM
	Local nOperation := oModel:GetOperation()
	//Local cNumBL := GetSx8Num( 'Z17', 'Z17_NUMBL' )

	// Somente exibe ParamBox na inclusão (operação 3)
	If nOperation == 3
		oModel:GetModel("EIC08BMASTER"):LoadValue("Z17_FILIAL", cFilLC)
		//oModel:GetModel("EIC08BMASTER"):LoadValue("Z17_NUMBL", cNumBL)
		oModel:GetModel("EIC08BMASTER"):LoadValue("Z17_LC", cNumLC)
	EndIf

	oView := FwViewActive()
	oView:Refresh()

Return nil


User Function EIC08BM()
    
    Local aParam := PARAMIXB
    Local xRet := .T.
    Local lInc := INCLUI
    Local lAlt := ALTERA
	Local cQuery := ""
	Local cAlias := GetNextAlias()

	//aParam[1]["ADATAMODEL"][1][1][2] //FILIAL
	//aParam[1]["ADATAMODEL"][1][2][2] //NUMBL
	//aParam[1]["ADATAMODEL"][1][3][2] //LC
    
	// - INCLUIR
    If aParam[2] = "FORMPOS" .AND. lInc = .T.

		cQuery := "	SELECT "
		cQuery += " Z17.R_E_C_N_O_  AS RECNOZ17, "
		cQuery += " Z17.Z17_LC  	AS LCZ17 "
		cQuery += " FROM " + RetSqlName("Z17") + " Z17 "
		cQuery += " WHERE 1=1 "
		cQuery += " AND Z17.D_E_L_E_T_ = ' ' "
		cQuery += " AND Z17.Z17_FILIAL = '"+aParam[1]["ADATAMODEL"][1][1][2]+"' "
		cQuery += " AND Z17.Z17_NUMBL = '"+aParam[1]["ADATAMODEL"][1][2][2]+"' "
		
		TCQUERY cQuery NEW ALIAS (cAlias)

		IF (cAlias)->(!Eof())
			IF (cAlias)->LCZ17 = Z17_LC
				MsgInfo("BL - {" + Alltrim(aParam[1]["ADATAMODEL"][1][2][2]) + "} ja vinculado a esta carta de credito. {"+Alltrim((cAlias)->LCZ17)+"}", "Caoa - BL")
			ELSE
				MsgInfo("BL - {" + Alltrim(aParam[1]["ADATAMODEL"][1][2][2]) + "} ja vinculado a outra carta de credito. {"+Alltrim((cAlias)->LCZ17)+"}", "Caoa - BL")
			ENDIF
			xRet := .F.
		ELSE
			xRet := .T.
		ENDIF
		
		(cAlias)->(DbCloseArea())

    // - ALTERAR
    Elseif aParam[2] = "FORMPOS" .AND. lAlt = .T.

		cQuery := "	SELECT "
		cQuery += " Z17.R_E_C_N_O_  AS RECNOZ17, "
		cQuery += " Z17.Z17_LC  	AS LCZ17 "
		cQuery += " FROM " + RetSqlName("Z17") + " Z17 "
		cQuery += " WHERE 1=1 "
		cQuery += " AND Z17.D_E_L_E_T_ = ' ' "
		cQuery += " AND Z17.Z17_FILIAL = '"+aParam[1]["ADATAMODEL"][1][1][2]+"' "
		cQuery += " AND Z17.Z17_NUMBL = '"+aParam[1]["ADATAMODEL"][1][2][2]+"' "
		
		TCQUERY cQuery NEW ALIAS (cAlias)

		IF (cAlias)->(!Eof())
			IF (cAlias)->LCZ17 = Z17_LC
				MsgInfo("BL - {" + Alltrim(aParam[1]["ADATAMODEL"][1][2][2]) + "} ja vinculado a esta carta de credito. {"+Alltrim((cAlias)->LCZ17)+"}", "Caoa - BL")
			ELSE
				MsgInfo("BL - {" + Alltrim(aParam[1]["ADATAMODEL"][1][2][2]) + "} ja vinculado a outra carta de credito. {"+Alltrim((cAlias)->LCZ17)+"}", "Caoa - BL")
			ENDIF
			xRet := .F.
		ELSE
			xRet := .T.
		ENDIF
		
		(cAlias)->(DbCloseArea())

    // - EXCLUIR
    Elseif aParam[2] = "FORMPOS" .AND. lAlt = .F. .AND. lInc = .F.
    
        xRet := .T.

    Endif
	
Return xRet
