//Bibliotecas
#Include 'Protheus.ch'
#Include 'FWMVCDef.ch'
 
//Variáveis Estáticas
Static cTitulo  := "Contas a Receber"
Static cAliasMVC := "SE1"
 
/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  F0242601  º Autor:Eduardo Bego Mantoan  º Data ³  10/12/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Cópiia título a receber			                          º±±
±±º          ³ Financeiro                          				    	  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function F0242601()

  	Local aArea   	:= FWGetArea()
	Local oBrowse
	
	Private aRotina := {}
    Private lAltera := .T. 
    Private LF040AUTO := .F.
    Private LALTERNAT := .T.

    PRIVATE cBancoAdt	:= SE1->E1_PORTADO  // CriaVar("A6_COD")
    PRIVATE cAgenciaAdt	:= SE1->E1_AGEDEP   // CriaVar("A6_AGENCIA")
    PRIVATE cNumCon		:= SE1->E1_CONTA    // ("A6_NUMCON")
    PRIVATE oEspeci
    PRIVATE nOldVenRea 	:= SE1->E1_VENCREA
    PRIVATE nOldValor 	:= SE1->E1_VALOR
    PRIVATE nOldIrrf  	:= SE1->E1_IRRF
    PRIVATE nOldIss		:= SE1->E1_ISS
    PRIVATE nOldInss  	:= SE1->E1_INSS
    PRIVATE nOldCsll  	:= SE1->E1_CSLL
    PRIVATE nOldPis		:= SE1->E1_PIS
    PRIVATE nOldCofins	:= SE1->E1_COFINS
    PRIVATE nOldIssBase	:= Iif(cPaisLoc == "BRA", SE1->E1_BASEISS, 0)

     	// //Definicao do menu
	aRotina := MenuDef()

	// //Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()
	oBrowse:DisableReport()

    //oBrowse:AddLegend( "SE1->SE1_STATUS = ' '  ", "GREEN",   "Ativo" )
    //oBrowse:AddLegend( "SE1->SE1_STATUS = '1' ", "RED",    "Inativo" )
     
	oBrowse:Activate()

	FWRestArea(aArea)

Return Nil
 
/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  MenuDef  º Autor:Eduardo Bego Mantoan  º Data ³  10/12/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Cópiia título a receber			                          º±±
±±º          ³ Financeiro                          				    	  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
Static Function MenuDef()
	Local aRot := {}

	//Adicionando opcoes do menu
    // MIT044/GAP019 (ID213) - 3.10: opcao "Incluir" removida de proposito.
    // Esta rotina e chamada EXCLUSIVAMENTE pelo U_INCTIT do painel FEBA
    // (xResZI0.prw), para titulos "Nao Encontrado" (ZI1_XCODST="5"). A
    // opcao "Copia" (F024261B) e a UNICA que grava de volta o vinculo
    // ZI1_PREFIX/ZI1_NUM/ZI1_PARCEL/ZI1_XCODST apos gerar o RA - sem esse
    // vinculo, o Estorno (C68ESTOR, tipo "RA") nunca localiza o titulo
    // gerado. "Incluir" fazia inclusao padrao SEM gravar esse vinculo,
    // deixando o RA orfao do ZI1. Nao usada em nenhum outro ponto do
    // projeto (conferido em 01/09/2026) - remocao segura.
    //ADD OPTION aRot TITLE "Incluir"      ACTION "VIEWDEF.F0242601" 	OPERATION 3 ACCESS 0
	//ADD OPTION aRot TITLE "Alterar"      ACTION "VIEWDEF.F0242601" 	OPERATION 4 ACCESS 0
	//ADD OPTION aRot TITLE "Excluir"      ACTION "VIEWDEF.F0242601" 	OPERATION 5 ACCESS 0
	ADD OPTION aRot TITLE "Visualizar"   ACTION "VIEWDEF.F0242601" 	OPERATION 1 ACCESS 0
    //ADD OPTION aRot TITLE "Copia"        ACTION "VIEWDEF.F0242601" 	OPERATION 9 ACCESS 0
    ADD OPTION aRot TITLE "Copia"        ACTION "u_F024261B()" 	OPERATION 9 ACCESS 0
 


Return aRot
 
/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ModelDef  º Autor:Eduardo Bego Mantoan  º Data ³  10/12/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Cópiia título a receber			                          º±±
±±º          ³ Financeiro                          				    	  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/

Static Function ModelDef()
    
    Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("F00426M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("SE1MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("SE1MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({})

Return oModel
 
/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ViewDef º Autor:Eduardo Bego Mantoan  º Data ³  10/12/25     º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Cópiia título a receber			                          º±±
±±º          ³ Financeiro                          				    	  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
Static Function ViewDef()

   	Local oModel := FWLoadModel("F0242601")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_SE1", oStruct, "SE1MASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_SE1", "TELA")
     
Return oView
 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  F024261B º Autor:Eduardo Bego Mantoan  º Data ³  10/12/25    º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Cópiia título a receber			                          º±±
±±º          ³ Financeiro                          				    	  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function F024261B()
    Local aArea        := GetArea()
    Local cTitulo      := "Cópia"
    Local cPrograma    := "F0242601"
    Local nOperation   := MODEL_OPERATION_INSERT

    Local cNum          := ""
    Local cIdCnab       := ""

    //Caso precise testar em algum lugar
    __lCopia     := .T.
     
    //Carrega o modelo de dados
    oModel := FWLoadModel(cPrograma)
    oModel:SetOperation(nOperation) // Inclusão
    oModel:Activate(.T.) // Ativa o modelo com os dados posicionados
    
    If !Empty(SE1->E1_NUM)

        cNum := SE1->E1_NUM

    ElseIf !Empty(SE1->E1_XREFER)

        cNum := SE1->E1_XREFER

    EndIf       
    cIdCnab := SE1->E1_IDCNAB

    //Setando os campos do cabeçalho
    oModel:SetValue("SE1MASTER", "E1_NUM", cNum)
    oModel:SetValue("SE1MASTER", "E1_STATUS", "A")
    oModel:SetValue("SE1MASTER", "E1_BAIXA", StoD(""))
    oModel:SetValue("SE1MASTER", "E1_NUMBOR", "")
    oModel:SetValue("SE1MASTER", "E1_DATABOR",StoD(""))
    oModel:SetValue("SE1MASTER", "E1_SITUACA", "0" )
    oModel:SetValue("SE1MASTER", "E1_PEDIDO", "")
    oModel:SetValue("SE1MASTER", "E1_ORIGEM", "FINA040")
    oModel:SetValue("SE1MASTER", "E1_SALDO", SE1->E1_VALOR)
    oModel:SetValue("SE1MASTER", "E1_XTPSAP", "AC")
    oModel:SetValue("SE1MASTER", "E1_XCODRAZ", "A")
    oModel:SetValue("SE1MASTER", "E1_HIST", "FEBA - " + cIdCnab + " - " + DtoC(dDataBAse))

    //oModel:SetValue("SE1MASTER", "E1_IDCNAB", SE1->E1_IDCNAB)    

    //Executando a visualização dos dados para manipulação
    nRet     := FWExecView( cTitulo , cPrograma, nOperation, /*oDlg*/, {|| .T. } ,/*bOk*/ , /*nPercReducao*/, /*aEnableButtons*/, /*bCancel*/ , /*cOperatId*/, /*cToolBar*/, oModel )
    __lCopia := .F.
    oModel:DeActivate()
     
    //Se a cópia for confirmada
    If nRet == 0

        If SE1->E1_TIPO=="RA "
            lDesdobr    := IF( SE1->E1_DESDOBR == "1", .T., .F.)
            nRecSe1     := SE1->(RECNO())
            F040GrvSE5(1,lDesdobr,cBancoAdt,cAgenciaAdt,cNumCon,nRecSe1)
        End
        
        SE1->(DbSetFilter({|| &("E1_FILIAL=='"+xFilial("SE1")+"' .And. E1_IDCNAB == '"+ AllTrim(cIdCnab) +"' ")}, "E1_FILIAL=='"+xFilial("SE1")+"' .And. E1_IDCNAB == '"+ AllTrim(cIdCnab) +"' "))

        SE1->(dbgotop())

        RecLock("ZI1",.F.)
            ZI1->ZI1_PREFIX     := SE1->E1_PREFIXO
            ZI1->ZI1_NUM        := SE1->E1_NUM
            ZI1->ZI1_PARCEL     := SE1->E1_PARCELA
            ZI1->ZI1_TPTIT      := SE1->E1_TIPO
            ZI1->ZI1_STATUS     := "Titulo baixado"
            ZI1->ZI1_XCODST     := "0" // MIT044/GAP019 (ID213) - 3.10: titulo regularizado via copia (F024261B), volta a fila de acompanhamento normal no FEBA (Entrada Confirmada)
        ZI1->(MsUnLock())  

    EndIf
     
    RestArea(aArea)
    
Return oModel
