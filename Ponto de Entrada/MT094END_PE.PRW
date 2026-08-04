#Include 'Protheus.ch'

/*
=======================================================================================================
Programa.:              MT094END
Autor....:              Sandro Ferreira
Data.....:              16/02/2022
Descricao / Objetivo:   Alteração de alçada para enviar a nova alçada para o fluig 
Doc. Origem:
Solicitante:            Compras
Uso......:              CAOA Montadora de Veiculos
Obs......: 
                        O ponto de entrada MT094END trás as seguintes informações: Número do Documento, Tipo do Documento, 
                        Operação que está sendo executada (Aprovação, Transferência e/ou Superior) e filial do documento 
                        com controle de alçadas, para serem usadas conforme necessidade do usuário. O mesmo não possui retorno 
                        e tem por finalidade somente mostrar as informações.
                        DAC -Denilso - 24/09/2025 
                        Ajustado para não validar tipo ligado a solicitação de Remessa tipo = ZR
=======================================================================================================
*/
 
User Function MT094END()
Local aArea	            := GetArea()
Local cTipo             := PARAMIXB[2]
Local nOpc              := PARAMIXB[3]
Local lOk               := .T.
Local cXML              := ""
Local cWSRetorno        := ""
Local cResposta         := ""
Local oXML              := nil
Local cErro             := ""
Local cAviso            := ""
Local cMailDestino      := "caoa_totvs_tst@caoa.com.br"
Local cMailCopia	      := ""
Local cAssunto	         := "Aprovacao - Pedido de Compra"
Local cHtml	            := ""
Local aAttach           := {}
Local lMsgErro          := .T.  
Local lMsgOK	         := .F.
Local cRotina           := "MT094END"
Local cObservacao       := ""
Local cReplyTo          := ""
Local oWsdl             := TWsdlManager():New()
Local cURLFluig         := GetMV("ES_XFLUIG5",,"https://caoa-fluig.totvscloud.com.br/webdesk/ECMWorkflowEngineService?wsdl")
Local _cGrpMot          := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS
Local _lEnviaFluig      := GetMV("FS_L015591", , .F.) 
Local _lAbilitaFluig    := GetMv("MV_KBFLUIG", , .F.)	

Private cFUsuario       := GetMV("ES_XFLUIG1",,"integrador")
Private cFSenha         := GetMV("ES_XFLUIG2",,"integrador")
Private cFEmpresa       := GetMV("ES_XFLUIG4",,"1")
Private cFIdUsuario     := GetMV("ES_XFLUIG3",,"integrador")
Private cFNumFluig      := Alltrim(PARAMIXB[1])  //Determina o processo se pedido ou solicitacao.
Private cFMensagem      := "Pedido cancelado pelo Usuario Protheus"
 
If _lAbilitaFluig .and. _lEnviaFluig //Desta Forma da para habilitar o Fluig e deixar desabilitado a Customiza??o 
   //Validar se For Remessa sair 
   If cTipo == "ZR"
      //SetKey (VK_F2,{||})  //não limpar pois voltara para o browse
      //SetKey (VK_F3,{||})
      Return lOk
   Endif 

   lOk := .T.

	//Id 559 - Parâmetro para desligar e ligar integrações com Fluig
   If _lEnviaFluig .And. ( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
      If (alltrim(cTipo) = 'IP' .OR. alltrim(cTipo) = 'PC' .OR. alltrim(cTipo) = 'CP') .and. ( nOpc = 1 .or. nOpc = 5 .or. nOpc = 6 ) //Aprova, Rejeita ou bloqueia
         IF alltrim(cTipo) = 'CP'
            IF nOpc = 1
               SC3->(DbSeek(xFilial("SC3")+alltrim(PARAMIXB[1])))
            ENDIF
            cFNumFluig := ALLTRIM(SC3->C3_XFLUIG5)
         ENDIF

         IF alltrim(cTipo) = 'IP' .OR. alltrim(cTipo) = 'PC'
            IF nOpc = 1
               SC7->(DbSeek(xFilial("SC7")+alltrim(PARAMIXB[1])))
            ENDIF
            cFNumFluig := ALLTRIM(SC7->C7_XFLUIG5)
         ENDIF

         Begin Sequence
         //Linha nova
         oWsdl:lSSLInsecure := .T.
            If  Empty(cFNumFluig) 
               U_ZFLUIF02(cEmpAnt,cFilAnt)
               Break  //Ignora na inclusao
            EndIf

            cXML := H_PE_MT110TOK() //Reaproveita o XML em solicitaÃ§Ã£o.

            ConOut(" ==>> cXML: ")
            ConOut(cXML)

            If  !( oWsdl:ParseURL(cURLFluig) )
               ConOut("MT120GRV: Problema para fazer o parse do WSDL!")
               ConOut(oWsdl:cError)
               //Alert("Fluig nao cancelou a aprovacao do pedido! 1 - " + oWsdl:cError)
               //PEDFLMAIL(oWsdl:cError)
               cObservacao := "Fluig nao cancelou a aprovacao do pedido! 1 - " + oWsdl:cError
               cHtml := "ERRO: Fluig nao cancelou a aprovacao do pedido! 1 - " + oWsdl:cError + "<br><br>"
               u_ZGENMAIL(cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,cRotina,	cObservacao	, cReplyTo	)
               lOk := .F.
               Break
            EndIf

            If  !( oWsdl:SetOperation( "cancelInstance" ) )
               ConOut("MT120GRV: Problema para setar o metodo cancelInstance()!")
               ConOut(oWsdl:cError)
               //Alert("Fluig nao cancelou a aprovacao do pedido! 2 - " + oWsdl:cError)
               //PEDFLMAIL(oWsdl:cError)
               cObservacao := "Fluig nao cancelou a aprovacao do pedido! 2 - " + oWsdl:cError
               cHtml := "ERRO: Fluig nao cancelou a aprovacao do pedido! 2 - " + oWsdl:cError + "<br><br>"
               u_ZGENMAIL(cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,cRotina,	cObservacao	, cReplyTo	)
               lOk := .F.
               Break
            EndIf

            If  !( oWsdl:SendSoapMsg( cXML ) ) .And. !("Unknown element cancelInstanceResponse" $ oWsdl:cError)
               ConOut("MT120GRV: Problema na execucao do metodo cancelInstance()!")
               ConOut(oWsdl:cError)
               //Alert("Fluig nao cancelou a aprovacao do pedido! 3 - " + oWsdl:cError)
               //PEDFLMAIL(oWsdl:cError)
               cObservacao := "Fluig nao cancelou a aprovacao do pedido! 3 - " + oWsdl:cError
               cHtml := "ERRO: Fluig nao cancelou a aprovacao do pedido! 3 - " + oWsdl:cError + "<br><br>"
               u_ZGENMAIL(cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,cRotina,	cObservacao	, cReplyTo	)
               lOk := .F.
               Break
            EndIf

            // Pega a mensagem de resposta
            cWSRetorno := oWsdl:GetSoapResponse()

            ConOut("cWSRetorno")
            ConOut(cWSRetorno)

            oXML := XMLParser(cWSRetorno,"_",@cErro,@cAviso)

            If  !( Empty(cErro) )
               ConOut( "MT120GRV: Erro no XML de retorno: " + cErro )
               //Alert("Fluig nao cancelou a aprovacao do pedido! 4 - " + cErro)
               //PEDFLMAIL(cErro)
               cObservacao := "Fluig nao cancelou a aprovacao do pedido! 4 - " + cErro
               cHtml := "ERRO: Fluig nao cancelou a aprovacao do pedido! 4 - " + cErro + "<br><br>"
               u_ZGENMAIL(cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,cRotina,	cObservacao	, cReplyTo	)
               lOk := .F.
               Break
            EndIf

            cResposta := oXML:_Soap_Envelope:_Soap_Body:_ns1_cancelInstanceResponse:_Result:Text

            If  (cResposta <> "OK") .And. !(("invalida" $ cResposta) .And. ("inativa" $ cResposta))
               //Alert("Fluig nao cancelou a aprovacao do pedido! 5 -" + cResposta)
               //PEDFLMAIL(cResposta)
               cObservacao := "Fluig nao cancelou a aprovacao do pedido! 5 - " + cResposta
               cHtml := "ERRO: Fluig nao cancelou a aprovacao do pedido! 5 - " + cResposta + "<br><br>"
               u_ZGENMAIL(cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,cRotina,	cObservacao	, cReplyTo	)
               lOk := .F.
               Break
            EndIf
                  
         End Sequence
      EndIf
   EndIf
	SCR->( MsUnLockAll() )
EndIf
RestArea(aArea)

Return(lOk)

Static Function PEDFLMAIL(cMsgErro)

Local cAssunto   := ""
Local cEmail     := ""
Default cMsgErro := ""

   cAssunto := "Aprovação - Pedido de Compra"
   cEmail   := 'caoa_totvs_tst@caoa.com.br'

   oProcess:=TWFProcess():New("00001",OemToAnsi("Aprovacao de Pedido"))
   oProcess:NewTask("000001","\templates\compras\pedido_compra_msg_fluig.html")
   oHtml:=oProcess:oHtml

   oProcess:cTo      := cEmail 
   oProcess:UserSiga := "000000"
   oProcess:cSubject := cAssunto   

   oHtml:ValByName( "ERRO" , cMsgErro )

   oProcess:oWf:lHtmlBody := .T.
   oProcess:Start()
   oProcess:Finish()	       
 
Return
