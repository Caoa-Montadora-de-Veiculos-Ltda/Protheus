#INCLUDE "PROTHEUS.CH"
#INCLUDE "tbiconn.ch"
#INCLUDE 'FWMVCDef.ch'
#INCLUDE "Totvs.ch"
#INCLUDE "rwmake.ch"
#INCLUDE 'parmtype.ch'

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: FUNCAO RESPONSAVEL POR CADASTRO DE DOCUMENTACAO DA CARTA DE CREDITO (EICLC100)
*/

Static cTitulo := "Cartas de Crédito - Documentacao"
Static cAliasMVC := "Z14"

User Function IDEIC08()

	Local aArea   := FWGetArea()
	Local oBrowse
	Local cFiltro
    
	Private aRotina := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	If Findfunction("EICLC100")
		cFiltro := " Z14_FILIAL = '"+SWC->WC_FILIAL+"' AND Z14_LC = '"+SWC->WC_LC_NUM+"' " 
		oBrowse:SetFilterDefault("@" + cFiltro)
	EndIf
	oBrowse:DisableDetails()

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Função que define o menu do programa
@return aRotina, Array com as opções do menu
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Incluir"                  ACTION "VIEWDEF.IDEIC08"     OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar"               ACTION "VIEWDEF.IDEIC08"     OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"                  ACTION "VIEWDEF.IDEIC08"     OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    				ACTION "VIEWDEF.IDEIC08"     OPERATION 5 ACCESS 0

Return aRotina

//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Função que define o modelo de dados
@return oModel, Objeto do modelo
/*/
//-------------------------------------------------------------------
Static Function ModelDef()

	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil
	
	/*
	If Findfunction("U_CMVSAP09")

		//Adicionando um gatilho, do codigo para data
		FWStruTriggger( ;
			"Z14_PO",;                                  //Campo Origem
			"Z14_CODBEN",;                              //Campo Destino
			"u_DadosSW2()",;           					//Regra de Preenchimento
			.F.,;                                       //Irá Posicionar?
			"",;                                        //Alias de Posicionamento
			0,;                                         //Índice de Posicionamento
			'',;                                        //Chave de Posicionamento
			NIL,;                                       //Condição para execução do gatilho
			"001");                                      //Sequência do gatilho
		
		
		oStruct:AddTrigger( ;
				aGatilhos[nAtual][01],; //Campo Origem
				aGatilhos[nAtual][02],; //Campo Destino
				aGatilhos[nAtual][03],; //Bloco de código na validação da execução do gatilho
				aGatilhos[nAtual][04];  //Bloco de código de execução do gatilho
			)

	ENDIF
	*/

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("EIC08M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("Z14MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription(cTitulo)
	oModel:GetModel("Z14MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({'Z14_FILIAL,Z14_NUMC'})
	//Chama o a tela para atrelar ao Pedido da SW2

Return oModel

//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Função que define a visualização
@return oView, Objeto da visualização
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	Local oModel := FWLoadModel("IDEIC08")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_ZZ4", oStruct, "Z14MASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_ZZ4", "TELA")

	//chamada para cadastros de despesas e renovacao de credito no sub-menu dentro da rotina
	//oView:AddUserButton("Renovar", "", {|| u_EIC08P() }, "Renovar Carta de Crédito")
	//oView:AddUserButton("Despesas", "", {||  u_EICTRACK() }, "Despesas da Carta de Crédito")

	If Findfunction("EICLC100")
		oView:SetAfterViewActivate({|| 	DadosSWC()})
	EndIf
	
Return oView


//-------------------------------------------------------------------
/*/{Protheus.doc} DadosSWC
Função para buscar dados do SCW
/*/
//-------------------------------------------------------------------

Static function DadosSWC()

	Local oModel := FWModelActive()
	Local cFilLC := SWC->WC_FILIAL
	Local cNumLC := SWC->WC_LC_NUM
	Local nOperation := oModel:GetOperation()

	// Somente exibe ParamBox na inclusão (operação 3)
	If nOperation == 3
		oModel:GetModel("Z14MASTER"):LoadValue("Z14_FILIAL", cFilLC)//Numero da carta de credito
		oModel:GetModel("Z14MASTER"):LoadValue("Z14_LC", cNumLC)//Numero da carta de credito
	EndIf

	oView := FwViewActive()
	oView:Refresh()

Return
