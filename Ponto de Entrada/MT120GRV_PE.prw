#INCLUDE 'PROTHEUS.CH'

/*
{Protheus.doc} u_MT120GRV
Ponto de entrada para confirmar a gravação do pedido de compras.
O Fluig será solicitado a cancelar a aprovacao caso retorne negativo os dados nao serao gravados.

@author  Sandro Gonçalves Ferreira
@version 1.0
@since   09/06/2022
@return  Nil  Sem retorno.
@sample
*/
User Function MT120GRV()
	Local aArea	As Array
	Local lOk	As Logical	

    Public  cCPY     
	Public  cINC 

	aArea	:= {SC7->(GetArea()), GetArea()}
	lOk 	:= .T.
		
	If  (Type("INCLUI") == "U")
		INCLUI := .F.
		cINC   := .T.
	EndIf
	
	If  (Type("LCOPIA") == "U")
		LCOPIA := .F.
		cCPY   := .T.
	EndIf

	If INCLUI
		Return lOk  //Ignora na inclusao
	Endif

	If lOk
		lOk := IntegFluig()
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})

Return(.T.)

/*/{Protheus.doc} IntegFluig
rotina de integração fluig encapsulada em função para melhor controle de manutenção/execução.

@type	User Function
@author	Rafael Riego
@since	02/02/2026
@return logical, verdadeiro em caso de sucesso
/*/
Static Function IntegFluig() As Logical

	Local cAviso		As Character
	Local cErro			As Character
	Local cResposta		As Character
	Local cURLFluig		As Character
	Local cWSRetorno	As Character
	Local cXML			As Character
	Local lOk			As Logical
	Local l120Inclui	As Logical
	Local nA			As Numeric
	Local oWsdl			As Object
	Local oXML			As Object

	Private cFEmpresa	As Character
	Private cFIdUsuario	As Character
	Private cFMensagem	As Character
	Private cFNumFluig	As Character
	Private cFSenha		As Character
	Private cFUsuario	As Character

	lOk := .T.

	//Id 559 - Parâmetro para desligar e ligar integrações com Fluig
	If GetMV("FS_L015591", .F., .F.) .And. GetMV("MV_KBFLUIG", .F., .F.) .And. (AllTrim(FwCodFil()) $ AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))) // GAP474 - ANAPOLIS
		cAviso		:= ""
		cErro		:= ""
		cResposta	:= ""
		cURLFluig	:= GetMV("ES_XFLUIG5",,"https://caoa-fluig.totvscloud.com.br/webdesk/ECMWorkflowEngineService?wsdl")
		cWSRetorno	:= ""
		cXML		:= ""
		l120Inclui	:= ParamIXB[2]
		oWsdl		:= TWSDLManager():New()
		cFEmpresa	:= GetMV("ES_XFLUIG4",, "1")
		cFIdUsuario	:= GetMV("ES_XFLUIG3",, "integrador")
		cFMensagem	:= "Pedido cancelado pelo Usuario Protheus"
		cFNumFluig	:= Alltrim(SC7->C7_XFLUIG5)  //Determina o processo se pedido ou solicitacao.
		cFSenha		:= GetMV("ES_XFLUIG2",, "integrador")
		cFUsuario	:= GetMV("ES_XFLUIG1",, "integrador")

		Begin Sequence
			//Linha nova
			oWsdl:lSSLInsecure := .T.
			If (l120Inclui  .Or. Empty(cFNumFluig))
				U_ZFLUIF02(cEmpAnt,cFilAnt)
				Break  //Ignora na inclusao
			EndIf

			cXML := H_PE_MT110TOK() //Reaproveita o XML em solicitação.
			ConOut(" ==>> cXML: ")
			ConOut(cXML)

			If !( oWsdl:ParseURL(cURLFluig) )
				ConOut("MT120GRV: Problema para fazer o parse do WSDL!")
				ConOut(oWsdl:cError)
				//Alert("Fluig nao cancelou a aprovacao do pedido!")
				lOk := .F.
				Break
			EndIf

			If !( oWsdl:SetOperation( "cancelInstance" ) )
				ConOut("MT120GRV: Problema para setar o metodo cancelInstance()!")
				ConOut(oWsdl:cError)
				//Alert("Fluig nao cancelou a aprovacao do pedido!")
				lOk := .F.
				Break
			EndIf

			If !( oWsdl:SendSoapMsg( cXML ) ) .And. !("Unknown element cancelInstanceResponse" $ oWsdl:cError)
				ConOut("MT120GRV: Problema na execucao do metodo cancelInstance()!")
				ConOut(oWsdl:cError)
				//Alert("Fluig nao cancelou a aprovacao do pedido!")
				lOk := .F.
				Break
			EndIf

			// Pega a mensagem de resposta
			cWSRetorno := oWsdl:GetSoapResponse()

			ConOut("cWSRetorno")
			ConOut(cWSRetorno)

			oXML := XMLParser(cWSRetorno,"_",@cErro,@cAviso)

			If !( Empty(cErro) )
				ConOut( "MT120GRV: Erro no XML de retorno: " + cErro )
				//Alert("Fluig nao cancelou a aprovacao do pedido!")
				lOk := .F.
				Break
			EndIf

			cResposta := oXML:_Soap_Envelope:_Soap_Body:_ns1_cancelInstanceResponse:_Result:Text

			If (cResposta <> "OK") .And. !(("invalida" $ cResposta) .And. ("inativa" $ cResposta))
				//Alert("Fluig nao cancelou a aprovacao do pedido!")
				lOk := .F.
				Break
			EndIf

			For nA := 1 to Len(aCols)
					GDFieldPut("C7_XFLUIG1", "N"      , nA)
					GDFieldPut("C7_XFLUIG3", "N"      , nA)
					GDFieldPut("C7_XFLUIG5", "       ", nA)
			Next nA
		End Sequence
	EndIf

Return lOk
