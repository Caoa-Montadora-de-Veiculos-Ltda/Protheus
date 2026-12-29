#Include "TOTVS.ch"

Static __cUsrOrig  As Character

/*/{Protheus.doc} F0150301
Guarda o código do usuário original que criou o pedido de compras para uso posterior. 
Id 503.

@type   User Function
@author Rafael Riego
@since  12/01/2026
@param  cUsrOrig, character, código do usuário a ser guardado
/*/
User Function F0150301(nOperacao As Numeric, lCopia As Logical)

    Local aArea		As Array
	Local cUsuario	As Character

    //Inclusão ou Cópia: Código do usuário atual
    If nOperacao == 3 .Or. lCopia
        __cUsrOrig := IIf(Empty(cUsuario := RetCodUsr()), "", cUsuario)
    //Visualização, Alteração ou Exclusão: código do criador do pedido
    ElseIf !(Empty(SC7->C7_XYLELG))
        __cUsrOrig := SC7->C7_XYLELG
    //Caso o código esteja vazio, grava o código do primeiro comprador (primeira linha)
    Else
        aArea := SY1->(GetArea())
        __cUsrOrig := Posicione("SY1", 01, FwXFilial("SY1", SC7->C7_FILIAL) + SC7->C7_COMPRA, "Y1_USER")
        RestArea(aArea)
    EndIf

Return Nil

/*/{Protheus.doc} F0150302
Retorna o código do usuário original

@type   User Function
@author Rafael Riego
@since  12/01/2026
@return character, código do usuário guardado
/*/
User Function F0150302() As Character
Return __cUsrOrig


/*/{Protheus.doc} F0150303
Busca os emails no pedido de compra atual e nas respectivas solicitações.
Obs.: SC7 deve estar posicionada

@type	User Function
@author	Rafael Riego
@since	09/01/2026
@param	aMailDest, array, emails destinatário (passado por referência)
@param	aMailCC, array, emails em cópia (passado por referência)
@param	lAprovac, logical, se for aprovação não considera fornecedor/solicitantes
@param	lRequisita, logical, se deve considerar os requisitantes ou não
/*/
User Function F0150303(aMailDest As Character, aMailCC As Character, lAprovac As Logical, lRequisita As Logical, cEmailAprv As Character)

	Local aArea			As Array
	Local aEmailsSC		As Array
	Local aSCVerific	As Array
	Local cChaveSC7		As Character
	Local cMailCC		As Character
	Local cMailDest		As Character
	Local nEmailSC		As Numeric

	Default lAprovac	:= .F.
	Default lRequisita	:= .T.
	Default cEmailAprv	:= ""

	aArea		:= {SC7->(GetArea()), SC1->(GetArea()), SY1->(GetArea()), SA2->(GetArea()), GetArea()}
	aSCVerific	:= {}
	cMailCC		:= ""
	cMailDest	:= ""

	If !lAprovac
		//Destinatário: Fornecedor
		AddMailUni(@cMailDest, Posicione("SA2", 01, FwXFilial("SA2") + SC7->(C7_FORNECE + C7_LOJA), "A2_EMAIL"))
		AddEmail(@cMailDest, SC7->C7_XFORMAI)
	EndIf

	//Cópia: Requisitante, Compradores da SC, Compradores do PC, Dono do Pedido (Criado Por)
	AddMailUni(@cMailCC, Posicione("SY1", 03, FwXFilial("SY1", SC7->C7_FILIAL) + SC7->C7_XYLELG, "Y1_EMAIL")) //Cód. Usuário
	If lRequisita
		AddEmail(@cMailCC, SC7->C7_XMAILRE) //E-mail Requisitante
		AddEmail(@cMailCC, SC7->C7_XREQMAI) //E-mail Solicitante
	EndIf

	cChaveSC7 := FwXFilial("SC7") + SC7->C7_NUM

	SC7->(DbGoTop())
	SC7->(MsSeek(cChaveSC7)) //Primeiro
	While SC7->(!(EoF())) .And. cChaveSC7 == SC7->(C7_FILIAL + C7_NUM)
		AddMailUni(@cMailCC, Posicione("SY1", 01, FwXFilial("SY1") + SC7->C7_COMPRA, "Y1_EMAIL")) //Cód. Comprador
		If !lAprovac
			//Caso tenha SC e não tenha sido pesquisada ainda
			If !(Empty(SC7->C7_NUMSC)) .And. AScan(aSCVerific, {|solicitacao| solicitacao == SC7->C7_NUMSC}) == 0
				// Caso o solicitante seja diferente do comprador, anexa email para envio do pdf
				AAdd(aSCVerific, SC7->C7_NUMSC)
				aEmailsSC   := {}
				//Pesquisa a SC presente na linha da SC7
				U_F0107310(1, @aEmailsSC,, SC7->C7_NUMSC)
				For nEmailSC := 1 To Len(aEmailsSC)
					AddMailUni(@cMailCC, aEmailsSC[nEmailSC])
				Next nEmailSC
				FwFreeArray(aEmailsSC)
			EndIf
		EndIf
		SC7->(DbSkip())
	End

	aMailDest	:= StrTokArr2(FormatMail(cMailDest), ";")
	aMailCC		:= StrTokArr2(FormatMail(cMailCC), ";")

	If lAprovac
		cEmailAprv := cMailCC
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} AddEmail
Adiciona todos os emails contidos no segundo parâmetro ao primeiro parâmetro (caso não esteja adicionada anteriormente).

@type	Static Function
@author	Rafael Riego
@since	09/01/2026
@param	cMainStr, character, string principal (deve ser passada por referência)
@param	cStringAdd, character, string a ser verificada e adicionada
@return	character, cMainStr (primeir param) retornada
/*/
Static Function AddEmail(cMainStr As Character, cStringAdd As Character) As Character

	Local aEmail		As Array
	Local nEmail		As Numeric

	Default cMainStr	:= ""
	Default cStringAdd	:= ""

	aEmail := StrTokArr2(AllTrim(cStringAdd), ";")

	For nEmail := 1 To Len(aEmail)
		AddMailUni(@cMainStr, aEmail[nEmail])
	Next nEmail

	FwFreeArray(aEmail)

Return cMainStr

/*/{Protheus.doc} AddMailUni
Adiciona UM email a string passada no primeiro parâmetro (caso não esteja adicionada anteriormente).

@type	Static Function
@author	Rafael Riego
@since	09/01/2026
@param	cMainStr, character, string principal (deve ser passada por referência)
@param	cStringAdd, character, string a ser verificada e adicionada
@return	character, cMainStr (primeir param) retornada
/*/
Static Function AddMailUni(cMainStr As character, cStringAdd As Character) As Character

	Local cNewString	As Character

	Default cMainStr	:= ""
	Default cStringAdd	:= ""

	cNewString := Lower(AllTrim(cStringAdd))

	//caso string preenchida adicionada a principal
	If !(Empty(cNewString))
		//Se já possui algum email no remetente
		If !(Empty(cMainStr))
			If !(Lower(cNewString) $ Lower(cMainStr))
				cMainStr += ";" + cNewString
			EndIf
		Else
			cMainStr := cNewString
		EndIf
	EndIf

Return cMainStr

/*/{Protheus.doc} FormatMail
Formata email garantindo que os espaços em branco sejam retirados.

@type	Static Function
@author	Rafael Riego
@since	09/01/2026
@param	cMailString, character, string de emails
@param	cToken, character, token de quebra de email
@return	character, string de emails tratada	
/*/
Static Function FormatMail(cMailString As Character, cToken As Character) As Character

	Local aEmail	As Array
	Local cEmailRet	As Character

	Default cMailString	:= ""
	Default cToken		:= ";"

	cEmailRet := ""

	//uso de StrTokArr2 para remover strings em branco
	aEmail := StrTokArr2(cMailString, cToken)

	AEval(aEmail, {|email| cEmailRet += ";" + AllTrim(email)})

Return SubStr(cEmailRet, 2) //retira primeiro caractere (;)
