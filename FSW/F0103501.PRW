#Include "TOTVS.ch"

Static __aRecSC7    := Nil
Static __cAlcAprv   := Nil
Static __aMailMed   := Nil

//MIT031 ID214/ID215 - Motivo apresentado na notificacao enviada ao Fornecedor
#DEFINE MOTEXTER "Para mais informações sobre o cancelamento, favor entrar em contato."


/*/{Protheus.doc} F0103501
Grava recnos dos registros da SC7 no momento da exclusao para posterior recuperaçao na funçao F0103505.
Função chamada no ponto de entrada MTA120G1.

@type   User Function
@author Rafael Riego
@since  10/11/2025
@update Saulo Colpa, 01/09/2026, captura dos e-mails da medicao (MIT031 ID214/ID215)
/*/
User Function F0103501(cPedido As Character)

	Local aArea     As Array
	Local cChaveSC7 As Character

	Default cPedido := ""

	aArea := {SC7->(GetArea()), GetArea()}

	If __aRecSC7 == Nil .And. !(Empty(cPedido))
		__cAlcAprv  := IIf(AlcadaAprv(), "1", "2")
		__aRecSC7   := {}
		__aMailMed  := {"", ""}
		cChaveSC7   := FwXFilial("SC7", SC7->C7_FILIAL) + cPedido

		SC7->(DbSetOrder(1))
		If SC7->(MsSeek(cChaveSC7))
			While SC7->(!(EoF())) .And. SC7->C7_FILIAL + SC7->C7_NUM == cChaveSC7
				AAdd(__aRecSC7, SC7->(RecNo()))
				//Os vinculos do pedido com a medicao sao limpos na restauracao do
				//item (F0103505), que ocorre antes do envio da notificacao. Os
				//e-mails da medicao precisam ser lidos aqui, enquanto existem.
				If Empty(__aMailMed[1]) .And. Empty(__aMailMed[2])
					BscMedMai(@__aMailMed)
				EndIf
				SC7->(DbSkip())
			End
		EndIf
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})

Return Nil


/*/{Protheus.doc} F0103502
Realiza a alteração no array aRotina da rotina MATA120/MATA121.

@type       User Function
@author     Rafael Riego
@since      10/11/2025
@param      aMenuDef, array, array aRotina para alteração
/*/
User Function F0103502(aMenuDef As Array)

	Local nItemMenu     As Numeric
	Local nLabelMenu    As Numeric
	Local nLabelFunc    As Numeric

	Default aMenuDef    := {}

	nLabelMenu := 1
	nLabelFunc := 2

	For nItemMenu := 1 To Len(aMenuDef)
		If Upper(aMenuDef[nItemMenu][nLabelMenu]) == "EXCLUIR"
			aMenuDef[nItemMenu][nLabelMenu] := "Cancelar"
			Exit
		EndIf
	Next nItemMenu

Return Nil

/*/{Protheus.doc} F0103503
Adiciona uma nova legenda e reordena as demais.

@type       User Function
@author     Rafael Riego
@since      10/11/2025
@param      aMenuDef, array, array aRotina para alteração
/*/
User Function F0103503(aCores As Array) As Array

	Local aCoresNew As Array
	Local nLegenda  As Numeric

	aCoresNew := {  {'C7_XSTATUS = "1"', SuperGetMV("FS_C010351", .F., "BR_PINK")},;
		{'C7_XSTATU2 = "1"', "BR_VERDE_ESCURO"}} //id 448 - Status Em Elaboracao

	For nLegenda := 1 To Len(aCores)
		AAdd(aCoresNew, AClone(aCores[nLegenda]))
	Next nLegenda

	FwFreeArray(aCores)

Return AClone(aCoresNew)

/*/{Protheus.doc} F0103504
Valida campo status cancelado.

@type       User Function
@author     Rafael Riego
@since      11/11/2025
@return     logical, verdadeiro caso permita executar
/*/
User Function F0103504(lHelp As Logical) As Logical

	Local lOk   As Logical

	Default lHelp := .T.

	If (lOK := SC7->C7_XSTATUS == "1")
		If lHelp
			Help(Nil, Nil, "Pedido Cancelado", Nil, "Não é possível realizar nenhuma movimentação no pedido selecionado.",;
				1, 0, Nil, Nil, Nil, Nil, Nil, {"Selecione um pedido com Status diferente de 'Cancelado'."})
		EndIF
	EndIf

Return !lOk

/*/{Protheus.doc} F0103505
Restaura item do pedido deletado e atualiza campo de status de cancelamento para 1=Cancelado.

@type       User Function
@author     Rafael Riego
@since      11/11/2025
@return     logical, verdadeiro caso permita executar
/*/
User Function F0103505(cStatus)

	Local nRecno    As Numeric

	If __aRecSC7 != Nil .And. Len(__aRecSC7) > 0
		For nRecno := 1 To Len(__aRecSC7)
			SC7->(DbGoTo(__aRecSC7[nRecno]))
			//Confirma item deletado antes de traze-lo de volta
			If SC7->(Deleted())
				RecLock("SC7", .F.)
				SC7->(DbRecall())
				SC7->C7_XSTATUS := "1" //pedido/item cancelado igual a sim
				SC7->C7_ENCER   := "E" //pedido/item encerrado igual a encerrado <-para que o pedido de compra nao apareça TOTVS COLABORAÇAO
				SC7->C7_XALCAPR := __cAlcAprv //estado da alçada no momento da exclusão
				//desvincula medição do contrato
				SC7->C7_CONTRA  := ""
				SC7->C7_CONTREV := ""
				SC7->C7_PLANILH := ""
				SC7->C7_MEDICAO := ""
				SC7->C7_ITEMED  := ""
				SC7->(MsUnLock())
				SC7->(DbCommit())
			EndIf
		Next nRecno
		FwFreeArray(__aRecSC7)
		__aRecSC7 := Nil
		__cAlcAprv := Nil
	EndIf

Return Nil

/*/{Protheus.doc} F0103506
Envia email para envolvidos informando que o pedido de compra foi cancelado.
Necessário estar posicionado no registro da SC7.

A notificacao interna e a notificacao ao Fornecedor sao confirmadas
separadamente. A notificacao ao Fornecedor so e oferecida quando a estrategia
de aprovacao do pedido estiver totalmente aprovada.

@type       User Function
@author     Rafael Riego
@since      27/11/2025
@update     Saulo Colpa, 01/09/2026, desmembramento das notificacoes (MIT031 ID214/ID215)
@history    18/11/2026 - Chamado 000987 - sem notificação quando o pedido é excluído pela revisão do contrato (CNTA300); continua no estorno da medição (CNTA121) e no cancelamento do pedido
@param      cNumPedido, character, número do pedido
@param      lCallMenu, logical, se chamado via menu
/*/
User Function F0103506(cNumPedido As Character, lCallMenu As Logical)

	Local cComplemt As Character
	Local cMensagem As Character
	Local cTitulo   As Character
	Local lEnvInt   As Logical
	Local lEnvExt   As Logical
	Local lEstorno  As Logical
	Local lExecuta  As Logical
	Local lRevCtr   As Logical

	Default cNumPedido  := SC7->C7_NUM
	Default lCallMenu   := .F.

	cComplemt   := ""
	cMensagem   := ""
	cTitulo     := "Aviso de Cancelamento: " + AllTrim(cNumPedido)
	lEnvInt     := .F.
	lEnvExt     := .F.
	lEstorno    := FunName() == "CNTA121"
	lExecuta    := .T.
	//Chamado 000987 - na revisão do contrato o padrão estorna a medição e exclui o pedido por dentro
	//(aprovação da revisão: CN300RevPd > CN121Estorn; Desfazer Revisão: CN300DesRv > EstMedRev > CN121Estorn).
	//Não é cancelamento do usuário: a notificação fica só no estorno da medição (CNTA121) e no cancelamento do pedido.
	lRevCtr     := FwIsInCallStack("CNTA300") .Or. FwIsInCallStack("CN300REVPD") .Or. FwIsInCallStack("CN300DESRV")

	If lRevCtr
		lExecuta := .F.
	ElseIf SC7->C7_XSTATUS != "1"
		Help(Nil, Nil, "Pedido Cancelado", Nil, "Pedido selecionado não se encontra cancelado.",;
			1, 0, Nil, Nil, Nil, Nil, Nil, {"Selecione um pedido com status igual a 'Cancelado'."})
		lExecuta := .F.
	ElseIf SC7->C7_XSTATU2 == "1" .And. !lEstorno //Id 645 - Pedidos em Elaboração não devem enviar notificação
		If lCallMenu
			Help(Nil, Nil, "Pedido Em Elaboração", Nil, "Pedido de compra cancelado em fase de elaboração.",;
				1, 0, Nil, Nil, Nil, Nil, Nil, {"Selecione um pedido efetivado com status igual a 'Cancelado'."})
		EndIf
		lExecuta := .F.
	EndIf

	If lExecuta .And. !lEstorno
		//MATA120 - a confirmação geral existente permanece inalterada. Respondendo
		//Não nenhuma notificação é enviada, como no comportamento atual.
		cComplemt   := IIf(SC7->C7_XENVMAI == "1", "Atenção: o e-mail já foi enviado ao Fornecedor." + CRLF + CRLF, "")
		cMensagem   := " Deseja enviar e-mail de notificação sobre o cancelamento aos envolvidos no processo? " + CRLF +;
			"Essa ação contempla o Requisitante, Os Solicitantes e o próprio Fornecedor (caso a estratégia de aprovação deste pedido de compra esteja " +;
			"totalmente aprovada). " + CRLF + CRLF + "Deseja continuar com o envio deste e-mail?"

		lExecuta := PergEnvio(cComplemt + cMensagem, cTitulo, .T.)
	EndIf

	If lExecuta

		//Notificação interna - Requisitante(s) e Solicitante(s), nunca o Fornecedor
		lEnvInt := PergEnvio("Deseja enviar e-mail de notificação sobre o cancelamento aos envolvidos no processo?" + CRLF + CRLF +;
			"Essa ação contempla o Requisitante e os Solicitantes." + CRLF + CRLF +;
			"Deseja continuar com o envio deste e-mail?", cTitulo, .T.)

		//Notificação ao Fornecedor - somente com a alçada totalmente aprovada
		If SC7->C7_XALCAPR == "1"
			lEnvExt := PergEnvio("Deseja enviar e-mail de notificação sobre o cancelamento ao Fornecedor?" + CRLF + CRLF +;
				"Deseja continuar com o envio deste e-mail?", cTitulo, .F.)
		EndIf

		If lEnvInt
			EnviaEmail(cNumPedido, .F.)
		EndIf

		If lEnvExt .And. EnviaEmail(cNumPedido, .T.)
			GrvEnvMail(cNumPedido)
		EndIf
	EndIf

	//Os e-mails da medicao valem para um unico cancelamento
	__aMailMed := Nil

Return Nil


/*/{Protheus.doc} F0103507
Modifica query que busca pedidos e itens do pedido nas rotinas documento de entrada e pré-nota de entrada.

@type       User Function
@author     Rafael Riego
@since      27/11/2025
@param      cQuery, caracter, query com filtros padrão
@param      nExecucao, numeric, momento da execuçao sendo: 1=Pedido (A103ForF4); 2=Item do Pedido (A103ItemPC)
@return     character, query com filtros customizados
/*/
User Function F0103507(cQuery As Character, nExecucao As Numeric) As Character

	cQuery := StrTran(cQuery, "ORDER BY", " AND C7_XSTATUS <> '1' ORDER BY")

Return cQuery

/*/{Protheus.doc} AlcadaAprv
Retorna se a estratégia de aprovação do pedido está totalmente concluída,
ou seja, se não existem itens da alçada pendentes de aprovação.

@type   Static Function
@author Rafael Riego
@since  28/11/2025
@return logical, verdadeiro quando não há pendência na alçada
/*/

Static Function AlcadaAprv() As Logical

	Local cQuery    As Character

	cQuery := " SELECT COUNT(0) ALCAPROV "
	cQuery += " FROM " + RetSQLName("SCR") + " SCR "
	cQuery += " WHERE SCR.D_E_L_E_T_ = ? "
	cQuery +=   " AND SCR.CR_FILIAL = ? "
	cQuery +=   " AND SCR.CR_NUM = ? "
	cQuery +=   " AND SCR.CR_TIPO IN (?, ?) "
	cQuery +=   " AND SCR.CR_STATUS <> ? "
	cQuery +=   " AND SCR.CR_STATUS <> ? "

Return MPSysExecScalar(ChangeQuery(cQuery), "ALCAPROV", {Space(1), FwXFilial("SCR"), SC7->C7_NUM, "IP", "PC", "03", "05"}) == 0

/*/{Protheus.doc} EnviaEmail
Monta e envia a notificacao de cancelamento do Pedido de Compra.

lEnvPrForn = .F. - notificacao INTERNA. Destinatarios: Requisitante(s) e
                   Solicitante(s). Traz o Motivo do cancelamento e a
                   Observacao de sistema. O Fornecedor nunca e destinatario
                   nem copia.
lEnvPrForn = .T. - notificacao EXTERNA. Destinatario: Fornecedor, com os
                   envolvidos em copia. Sem qualquer informacao interna: o
                   Motivo e substituido pela mensagem padrao e a Observacao
                   informa apenas o cancelamento.

@type	Static Function
@author	Rafael Riego
@since	26/11/2025
@update	Saulo Colpa, 01/09/2026, separacao interno/externo (MIT031 ID214/ID215)
@param	cNumPedido, character, número do pedido cancelado
@param	lEnvPrForn, logical, se deve enviar email ao fornecedor
@return logical, se o email foi enviado com sucesso ou não
/*/
Static Function EnviaEmail(cNumPedido As Character, lEnvPrForn As Logical) As Logical

	Local aArea         As Array
	Local aItensPed     As Array
	Local aMailMed      As Array
	Local cAssunto      As Character
	Local cChaveSC7     As Character
	Local cComCopia     As Character
	Local cDestinata    As Character
	Local cHTML         As Character
	Local cMotivo       As Character
	Local cObsLinha     As Character
	Local lEnvEmail     As Logical
	Local nItem         As Numeric

	Default cNumPedido := SC7->C7_NUM
	Default lEnvPrForn := .F.

	aArea       := {SC7->(GetArea()), GetArea()}
	aItensPed   := {}
	aMailMed    := MedMails()
	cAssunto    := ""
	cChaveSC7   := FwXFilial("SC7", SC7->C7_FILIAL) + cNumPedido
	cComCopia   := ""
	cDestinata  := ""
	cHTML       := ""
	cMotivo     := ""
	cObsLinha   := ""
	lEnvEmail   := .F.

	SC7->(DbSetOrder(1))
	If !(SC7->(DbSeek(cChaveSC7)))
		AEval(aArea, {|area| FwRestArea(area)})
		Return lEnvEmail
	EndIf

	cAssunto := "Cancelamento do Pedido de Compra " + AllTrim(cNumPedido)

	If !lEnvPrForn

		//Envolvidos da medição estornada, quando o cancelamento vier do estorno
		AddEmail(@cDestinata, aMailMed[1]) // Requisitante da medição
		AddEmail(@cDestinata, aMailMed[2]) // Responsável pela medição
		AddEmail(@cDestinata, SC7->C7_XREQMAI) // Solicitantes
		AddEmail(@cDestinata, SC7->C7_XMAILRE) // Requisitante

		cObsLinha := " O Pedido " + AllTrim(cNumPedido) + " cancelado por " + __cUserId + " - " + AllTrim(cUserName) + ;
			" em " + DToC(Date()) + Iif(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()

		cMotivo := BscMotCanc()

	Else

		AddEmail(@cDestinata, SC7->C7_XFORMAI) // Fornecedor
		AddEmail(@cComCopia, aMailMed[1]) // Requisitante da medição
		AddEmail(@cComCopia, aMailMed[2]) // Responsável pela medição
		AddEmail(@cComCopia, SC7->C7_XREQMAI) // Solicitantes
		AddEmail(@cComCopia, SC7->C7_XMAILRE) // Requisitante

		cObsLinha := "O Pedido " + AllTrim(cNumPedido) + " foi cancelado."
		cMotivo   := MOTEXTER

		//Sem e-mail do Fornecedor a notificação externa não tem destinatário e
		//seria entregue apenas aos envolvidos internos, sem o motivo real
		If Empty(AllTrim(cDestinata))
			ConOut("[F0103501] Pedido " + AllTrim(cNumPedido) + " - Fornecedor sem e-mail cadastrado. Notificacao externa nao enviada.")
			AEval(aArea, {|area| FwRestArea(area)})
			Return lEnvEmail
		EndIf

	EndIf

	While SC7->(!(EoF())) .And. SC7->C7_FILIAL + SC7->C7_NUM == cChaveSC7

		If SC7->C7_XSTATUS == "1"
			AAdd(aItensPed, {SC7->C7_NUM, SC7->C7_ITEM, SC7->C7_PRODUTO, AllTrim(SC7->C7_DESCRI)})
		EndIf

		SC7->(DbSkip())

	End

	If Len(aItensPed) > 0

		cHTML := "<HTML>"
		cHTML += "<br>Cancelamento do Pedido de Compra Nº " + cNumPedido + "</br>"
		cHTML += '<table border="1">'
		cHTML += "  <thead>"
		cHTML += "      <tr>"
		cHTML += "          <th>Item</th>"
		cHTML += "          <th>Produto</th>"
		cHTML += "          <th>Descrição</th>"
		cHTML += "      </tr>"
		cHTML += "  </thead>"
		cHTML += "  <tbody>"

		For nItem := 1 To Len(aItensPed)
			cHTML += "      <tr>"
			cHTML += "          <td>" + aItensPed[nItem][2] + "</td>"
			cHTML += "          <td>" + aItensPed[nItem][3] + "</td>"
			cHTML += "          <td>" + aItensPed[nItem][4] + "</td>"
			cHTML += "      </tr>"
		Next nItem

		cHTML += "      <tr>"
		cHTML += "          <th>Motivo</th>"
		cHTML += '          <td colspan="2">' + cMotivo + "</td>"
		cHTML += "      </tr>"
		cHTML += "      <tr>"
		cHTML += "          <th>Observação</th>"
		cHTML += '          <td colspan="2">' + cObsLinha + "</td>"
		cHTML += "      </tr>"
		cHTML += "  </tbody>"
		cHTML += "</table>"
		cHTML += "<br></br>"

		cDestinata := FormatMail(cDestinata)
		cComCopia  := FormatMail(cComCopia)

		lEnvEmail := EmailPrevi(cAssunto, cHTML, cDestinata, cComCopia, lEnvPrForn)

	EndIf

	AEval(aArea, {|area| FwRestArea(area)})

Return lEnvEmail


/*/{Protheus.doc} AddEmail
Realiza tratativa de campos memo.

@type	Static Function
@author	Rafael Riego
@since	26/11/2025
@param	cMainStr, character, string principal (deve ser passada por parâmetro)
@param	cStringAdd, character, string a ser verificada e adicionada
@return	character, cMainStr (primeir param) retornada
/*/
Static Function AddEmail(cMainStr As character, cStringAdd As Character) As Character

	Default cMainStr	:= ""
	Default cStringAdd	:= ""

	//caso string preenchida adicionada a principal
	If !(Empty(cStringAdd))
		//Se já possui algum email no remetente
		If !(Empty(cMainStr))
			If !(AllTrim(Upper(cStringAdd)) $ Upper(cMainStr))
				cMainStr += ";" + AllTrim(cStringAdd)
			EndIf
		Else
			cMainStr := AllTrim(cStringAdd)
		EndIf
	EndIf

Return cMainStr

/*/{Protheus.doc} FormatMail
Formata email garantindo que os espaços em branco sejam retirados.

@type	Static Function
@author	Rafael Riego
@since	26/11/2025
@param	cMailString, character, string de emails
@param	cToken, character, token de quebra de email
@return	character, string de emails tratada
/*/
Static Function FormatMail(cMailString As Character, cToken As Character) As Character

	Local aEmail	As Array
	Local cEmailRet	As Character

	Default cMailString := ""
	Default cToken		:= ";"

	cEmailRet := ""

	//uso de StrTokArr2 para remover strings em branco
	aEmail := StrTokArr2(cMailString, cToken)

	AEval(aEmail, {|email| cEmailRet += ";" + AllTrim(email)})

Return SubStr(cEmailRet, 2) //retira primeiro caractere (;)

/*/{Protheus.doc} GrvEnvMail
Grava campo status do envio de email de cancelamento.

@type	Static Function
@author	Rafael Riego
@since	01/12/2025
@param	cNumPedido, character, número do pedido cancelado
/*/
Static Function GrvEnvMail(cNumPedido As Character)

	Local aArea     As Array
	Local cChaveSC7 As Character

	Default cNumPedido := SC7->C7_NUM

	aArea       := {SC7->(GetArea()), GetArea()}
	cChaveSC7   := FwXFilial("SC7", SC7->C7_FILIAL) + cNumPedido

	SC7->(DbSetOrder(1))
	If SC7->(DbSeek(cChaveSC7))
		While SC7->(!(EoF())) .And. SC7->C7_FILIAL + SC7->C7_NUM == cChaveSC7
			RecLock("SC7", .F.)
			SC7->C7_XENVMAI := "1"
			SC7->(MsUnlock())
			SC7->(DbSkip())
		End
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} BscMotCanc
Busca motivo do cancelamento do Pedido de Compra para enviar aos envolvidos do processo. Nunca enviar ao fornecedor.

@type   Static Function
@author Rafael Riego
@since  01/12/2025
/*/
Static Function BscMotCanc() As Character

	Local cQuery    As Character

	cQuery := " SELECT SZH.ZH_MOTIVO MOTIVO "
	cQuery += " FROM " + RetSQLName("SZH") + " SZH "
	cQuery += " WHERE SZH.D_E_L_E_T_ = ? "
	cQuery +=   " AND SZH.ZH_FILIAL = ? "
	cQuery +=   " AND SZH.ZH_ORIGEM = ? "
	cQuery +=   " AND SZH.ZH_DOCTO = ? "
	cQuery +=   " AND SZH.ZH_CAMPO = ? "
	cQuery +=   " AND SZH.ZH_OPER = ? "
	cQuery +=   " AND ROWNUM = 1 "
	cQuery += " ORDER BY SZH.R_E_C_N_O_ DESC "

Return MPSysExecScalar(ChangeQuery(cQuery), "MOTIVO", {Space(1), FwXFilial("SZH", SC7->C7_FILIAL), "PC", SC7->C7_NUM, "*", "E"})

/*/{Protheus.doc} EmailPrevi
Tela que exibe prévia e envia email caso confirmada.

@type   Static Function
@author Rafael Riego
@since  01/12/2025
@param  cAssunto, character, assunto do email
@param  cHTML, character, corpo do email
@param  cDestinata, character, destinatários
@param  cComCopia, character, emails cópia
@param  lEnvPrForn, logical, se é envio para fornecedor ou não
@return logical, se email foi enviado ou nao
/*/
Static Function EmailPrevi(cAssunto As Character, cHTML As Character, cDestinata As Character, cComCopia As Character, lEnvPrForn As Logical) As Logical

	Local cRemetente    As Character
	Local cTitulo       As Character
	Local lEnvia        As Logical
	Local oAssunto      As Object
	Local oComCopia     As Object
	Local oCourierNw    As Object
	Local oDestinata    As Object
	Local oDlgEmail     As Object
	Local oPanelEdit    As Object
	Local oRemetente    As Object
	Local oSimpEdit     As Object

	lEnvia      := .T.
	cRemetente  := "(E-mail padrão de envio - não é possível modificá-lo)"

	If !(IsBlind())
		lEnvia      := .F.
		oCourierNw  := TFont():New("Courier New",,,,.F.,,,,,.F.,.F.)

		cTitulo := cAssunto + IIf(lEnvPrForn, " - NOTIFICAÇÃO PARA FORNECEDOR", " - EMAIL INTERNO")

		DEFINE MSDIALOG oDlgEmail FROM 0,0 TO 600,880 TITLE cTitulo OF oMainWnd PIXEL

		oPanelEdit  := TPanel():New(087, 035, "", oDlgEmail,,,, RGB(000, 000, 000), RGB(254, 254, 254), 400, 170)
		oSimpEdit   := TSimpleEditor():Create(oPanelEdit)
		oSimpEdit:lAutoIndent   := .T.
		oSimpEdit:nWidth        := oPanelEdit:nWidth
		oSimpEdit:nHeight       := oPanelEdit:nHeight
		oSimpEdit:TextFormat(1) //1=Html; 2=Plain Text
		oSimpEdit:TextSize(11)
		oSimpEdit:Load(cHTML)
		oSimpEdit:Refresh()

		@ 014, 005 Say "Anexo: "        Size 100, 10 Pixel Of oDlgEmail

		@ 030, 005 Say "De: "           Size 100, 10 Pixel Of oDlgEmail
		@ 030, 035 Get oRemetente VAR cRemetente MEMO SIZE 400, 10 Valid !(Empty(cDestinata)) Of oDlgEmail PIXEL FONT oCourierNw

		@ 042, 005 Say "Para: "         Size 100, 10 Pixel Of oDlgEmail
		@ 042, 035 Get oDestinata VAR cDestinata MEMO SIZE 400, 14 Valid !(Empty(cDestinata)) Of oDlgEmail PIXEL FONT oCourierNw

		@ 058, 005 Say "C.C.: "         Size 100, 10 Pixel Of oDlgEmail
		@ 058, 035 Get oComCopia VAR cComCopia MEMO SIZE 400, 14  Of oDlgEmail PIXEL FONT oCourierNw

		@ 074, 005 Say "Assunto: "      Size 100, 10 Pixel Of oDlgEmail
		@ 074, 035 Get oAssunto VAR cAssunto SIZE 400, 10  Of oDlgEmail PIXEL FONT oCourierNw

		@ 010, 300 BUTTON '&Cancela'    Size 55, 15 Action(oDlgEmail:End()) of oDlgEmail Pixel                //210, 300
		@ 010, 360 BUTTON '&Envia'      Size 55, 15 Action(lEnvia := .T., oDlgEmail:End()) of oDlgEmail Pixel //210, 360

		Activate MsDialog oDlgEmail
	EndIf

	If lEnvia
		cRemetente  := ""
		lEnvia      := U_ZGENMAIL(cDestinata, cComCopia, cAssunto, cHTML,, !(IsBlind()), .F., "MATA120", cAssunto,, cRemetente)
	EndIf

Return lEnvia

/*/{Protheus.doc} F0103508
Reseta os campos de cancelamento para que na cópia o pedido já não se inicie como "cancelado".

@type   User Function
@author Rafael Riego
@since  03/12/2025
/*/
User Function F0103508()

	Local aArea         As Array
	Local nLinha        As Numeric
	Local nPosAlcApr    As Numeric
	Local nPosCancel    As Numeric
	Local nPosEvMail    As Numeric

	aArea := {SC7->(GetArea()), GetArea()}

	nPosAlcApr := AScan(aHeader, {|cabecalho| cabecalho[2] == "C7_XALCAPR"})
	nPosCancel := AScan(aHeader, {|cabecalho| cabecalho[2] == "C7_XSTATUS"})
	nPosEvMail := AScan(aHeader, {|cabecalho| cabecalho[2] == "C7_XENVMAI"})

	DbSelectArea("SC7")

	//Só preenche caso o campo customizado esteja no dicionário de dados
	For nLinha := 1 To Len(aCols)
		If nPosAlcApr > 0
			aCols[nLinha][nPosAlcApr] := "2"
		EndIf
		If nPosCancel > 0
			aCols[nLinha][nPosCancel] := "2"
		EndIf
		If nPosEvMail > 0
			aCols[nLinha][nPosEvMail] := "2"
		EndIf
	Next nLinha

	AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} PergEnvio
Confirma com o usuário o envio de uma notificação.

Em execução sem interface (job, schedule ou rotina automática) a pergunta não
é apresentada e o conteúdo padrão informado é assumido, evitando que o
processamento fique em espera indefinida.

@type	Static Function
@author	Saulo Colpa
@since	01/09/2026
@param	cTexto, character, texto da pergunta
@param	cTitulo, character, título da janela
@param	lPadrao, logical, resposta assumida quando não há interface
@return	logical, verdadeiro quando o envio foi confirmado
/*/
Static Function PergEnvio(cTexto As Character, cTitulo As Character, lPadrao As Logical) As Logical

	Local lRet As Logical

	Default cTexto  := ""
	Default cTitulo := ""
	Default lPadrao := .F.

	lRet := lPadrao

	If Type("oMainWnd") == "O"
		lRet := FwAlertYesNo(cTexto, cTitulo)
	EndIf

Return lRet

/*/{Protheus.doc} MedMails
Retorna os e-mails da medição capturados no início do cancelamento.

@type	Static Function
@author	Saulo Colpa
@since	01/09/2026
@return	array, {Requisitante da medição, Responsável pela medição}
/*/
Static Function MedMails() As Array

	Local aRet As Array

	aRet := {"", ""}

	If __aMailMed != Nil .And. Len(__aMailMed) >= 2
		aRet := {__aMailMed[1], __aMailMed[2]}
	EndIf

Return aRet

/*/{Protheus.doc} BscMedMai
Busca na medição de contrato os e-mails do requisitante e do responsável,
a partir do vínculo do item do pedido posicionado na SC7.

Necessário estar posicionado no registro da SC7. A leitura ocorre antes da
restauração do item (F0103505), que limpa os campos de vínculo do pedido com
a medição.

@type	Static Function
@author	Saulo Colpa
@since	01/09/2026
@param	aMails, array, array de dois elementos preenchido por referência
@return	Nil
/*/
Static Function BscMedMai(aMails As Array)

	Local aArea    As Array
	Local cChave   As Character
	Local cMedicao As Character
	Local nPosCpo  As Numeric

	Default aMails := {"", ""}

	If Empty(SC7->C7_MEDICAO) .Or. Empty(SC7->C7_CONTRA)
		Return Nil
	EndIf

	aArea    := {CND->(GetArea()), GetArea()}
	cMedicao := PadR(AllTrim(SC7->C7_MEDICAO), TamSX3("CND_NUMMED")[1])
	cChave   := FwXFilial("CND", SC7->C7_FILIAL) + cMedicao

	CND->(DbSetOrder(4)) //CND_FILIAL+CND_NUMMED
	If CND->(DbSeek(cChave))
		While CND->(!(EoF())) .And. CND->CND_FILIAL + CND->CND_NUMMED == cChave
			//A ordem não contempla o contrato, a medição correta é confirmada aqui
			If AllTrim(CND->CND_CONTRA) == AllTrim(SC7->C7_CONTRA) .And. ;
				AllTrim(CND->CND_REVISA) == AllTrim(SC7->C7_CONTREV)

				If (nPosCpo := CND->(FieldPos("CND_REQMAI"))) > 0
					aMails[1] := AllTrim(CND->(FieldGet(nPosCpo)))
				EndIf

				//Campo customizado, pode não existir em todos os ambientes
				If (nPosCpo := CND->(FieldPos("CND_XMAILR"))) > 0
					aMails[2] := AllTrim(CND->(FieldGet(nPosCpo)))
				EndIf

				Exit
			EndIf
			CND->(DbSkip())
		End
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})

Return Nil
