//Bibliotecas
#Include 'Protheus.ch'

/*
* Função.......: IAP100MNU
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Ponto de entrada para inclusão de botões no aRotina (Ações Relacionadas) do controle de câmbio.
* Responsável..: R.Melo - TOTVS
* Data.........: 01/11/2024
* Update.......: adicionado Contrato FINIMP no menu
*/
User Function IAP100MNU()

    Local aRet:= {}

    AADD(aRet, {"Anexa documento"               ,"U_SWADOC()"       ,0  ,7} )
    AADD(aRet, {"Tracker Cambio"                ,"U_CAOTRA01()"     ,0  ,7} )
    AADD(aRet, {"Contrato FINIMP"               ,"U_F0108301()"     ,0  ,7} )
    AADD(aRet, {"Controle de Câmbio x FINIMP"   ,"U_F0108311()"     ,0  ,7} )
    AADD(aRet, { "Tarifas/IOF"                  ,"U_F0122310(.T.)"  ,0  ,7} )

    //ACSJ - 04/11/2026 - Mantido como comentários apenas como histórico
    //If cUsrID == '000000'
    //  AADD(aRet, {"Bloqueia Registro",            "U_SWABLQ('1')",    0,  7} )
    //  AADD(aRet, {"Desbloqueia Registro",         "U_SWABLQ('2')",    0,  7} )
    //  AADD(aRet, {"Banco da Empresa",             "U_SWABANCO()",     0,  4, 0, Nil})
	//Endif

		
Return aRet

/*
* Função.......: SWABLQ
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Bloqueia/Desbloqueia através do campo WA_REGBLQ
* Responsável..: R.Melo - TOTVS
* Data.........: 01/11/2024
*/
User Function SWABLQ(nFunc)

	Local cTabSwb:= ''
	Local cMsg:= ''
	Local cMotivo:= ''
	Local lRet:= .F.
	Local nTamObserv := TamSX3("WA_OBS")[1]
	Local aAreaSWA:= SWA->(GetArea())
	Local aAreaSWB:= SWB->(GetArea())
	nReSWa:= SWA->(Recno())
	nReSWB:= SWB->(Recno())


	Default nFunc := '1'

	cMsg:= Iif(nFunc == '1', 'Bloqueado', 'Desbloqueado')

	If nFunc == SWA->WA_REGBLQ
		MsgInfo("O registro ja se encontra " + cMsg + '! Verifique a opcao escolhida!')
		Return
	Endif

	cQuery:= " SELECT * "								    + CRLF
	cQuery+= "   FROM " + RetSqlName("SWB")					+ CRLF
	cQuery+= "  WHERE WB_FILIAL   = '"+xFilial('SWB')+"'"	+ CRLF
	cQuery+= "    AND WB_HAWB     = '"+SWA->WA_HAWB +"'"    + CRLF
	cQuery+= "    AND D_E_L_E_T_ <> '*' "                   + CRLF

	cTabSwb := MPSysOpenQuery(cQuery)

	DbSelectArea((cTabSwb))
	(cTabSwb)->(DbGoTop())

	While (cTabSwb)->(!EOF())
		If Empty((cTabSwb)->WB_CA_DT)
			lRet:= .T.
		Endif
		(cTabSwb)->(dbSkip())
	Enddo

	(cTabSwb)->(DbCloseArea())

	If lRet
		aRet:= xTelEic()
		lRet:= aRet[1]
		cMotivo:= aRet[2]

		If Empty(cMotivo)
			MsgInfo('Informe um motivo para Bloquear/Desbloquear o registro!')
		Else
			If lRet
				cObservacao:= MSMM(SWA->WA_OBS,nTamObserv) + CRLF + 'Motivo: '+ cMotivo  + CRLF + cMsg + " no dia " + dToC(Date()) + " as " + Time() + " - " + 'User: ' + cUsername +  CRLF + '-----------------------------------------------------------------------------------------------------------------------------'
				Reclock('SWA',.F.)
				SWA->WA_REGBLQ:= nFunc
				MSMM(, nTamObserv, , cObservacao, 1, , , "SWA", "WA_OBS")
				SWA->(MsUnlock())
				MsgInfo("Registro " + cMsg + ' com sucesso')
			Endif
		Endif

	Else
		MsgInfo("Registros liquidados não podem ser bloqueados/desbloqueados")
	Endif

	RestArea(aAreaSWA)
	RestArea(aAreaSWB)
Return

/*
* Função.......: SWADOC
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Função que inclui o botão de Banco de Conhecimento no Borwse
* Responsável..: R.Melo - TOTVS
* Data.........: 01/11/2024
*/
User Function SWADOC()

	Local aArea    := GetArea()
	MsDocument( "SWA", SWA->( recno() ), 4 )
	RestArea( aArea )

Return(.T.)

/*/{Protheus.doc} User Function xTelEic
Funcao com tela customizada usando a classe TDialog 
@type  Function
@author savyt
@since 01/12/2024 
/*/

Static Function xTelEic()
	Local aArea         := FWGetArea()
	Local nCorFundo     := RGB(238, 238, 238)
	Local nJanAltura    := 289
	Local nJanLargur    := 400
	Local cJanTitulo    := 'Motivo do Bloqueio/Desbloqueio'
	Local lDimPixels    := .T.
	Local lCentraliz    := .T.
	Local nObjLinha     := 0
	Local nObjColun     := 0
	Local nObjLargu     := 0
	Local nObjAltur     := 0
	Local lRet			:= .F.
	Private cFontNome   := 'Tahoma'
	Private oFontPadrao := TFont():New(cFontNome, , -12)
	Private oDialogPvt
	Private bBlocoIni   := {|| /*fSuaFuncao()*/ } //Aqui voce pode acionar funcoes customizadas que irao ser acionadas ao abrir a dialog
	//objeto0
	Private oSayObj0
	Private cSayObj0    := 'Informe o motivo do Bloqueio/Desbloqueio do Registro'
	//objeto2
	Private oBtnObj2
	Private cBtnObj2    := 'Confirma'
	Private bBtnObj2    := {|| lRet:= .T., oDialogPvt:End()}
	//objeto4
	Private oMulObj4
	Private cMulObj4    := ''

	//Cria a dialog
	oDialogPvt := TDialog():New(0, 0, nJanAltura, nJanLargur, cJanTitulo, , , , , , nCorFundo, , , lDimPixels)

	//objeto0 - usando a classe TSay
	nObjLinha := 19
	nObjColun := 20
	nObjLargu := 200
	nObjAltur := 10
	oSayObj0  := TSay():New(nObjLinha, nObjColun, {|| cSayObj0}, oDialogPvt, /*cPicture*/, oFontPadrao, , , , lDimPixels, /*nClrText*/, /*nClrBack*/, nObjLargu, nObjAltur, , , , , , /*lHTML*/)

	//objeto2 - usando a classe TButton
	nObjLinha := 120
	nObjColun := 73
	nObjLargu := 50
	nObjAltur := 15
	oBtnObj2  := TButton():New(nObjLinha, nObjColun, cBtnObj2, oDialogPvt, bBtnObj2, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

	//objeto4 - usando a classe TMultiGet
	nObjLinha := 44
	nObjColun := 23
	nObjLargu := 150
	nObjAltur := 65
	oMulObj4  := TMultiGet():New(nObjLinha, nObjColun, {|u| Iif(PCount() > 0 , cMulObj4 := u, cMulObj4)}, oDialogPvt, nObjLargu, nObjAltur, oFontPadrao, , , , , lDimPixels, , , /*bWhen*/, , , /*lReadOnly*/, /*bValid*/, , , /*lNoBorder*/, .T.)


	//Ativa e exibe a janela
	oDialogPvt:Activate(, , , lCentraliz, , , bBlocoIni)

	FWRestArea(aArea)

Return {lRet,cMulObj4}


User Function SWABANCO()

    Local aArea         := FWGetArea()
    Local nCorFundo     := RGB(238, 238, 238)
    Local nJanAltura    := 193
    Local nJanLargur    := 404 
    Local cJanTitulo    := 'Manutenão de Bancos'
    Local lDimPixels    := .T. 
    Local lCentraliz    := .T. 
    Local nObjLinha     := 0
    Local nObjColun     := 0
    Local nObjLargu     := 0
    Local nObjAltur     := 0
    Private cFontNome   := 'Tahoma'
    Private oFontPadrao := TFont():New(cFontNome, , -12)
    Private oDialogPvt 
    Private bBlocoIni   := {|| }
    //objeto2 
    Private oSayObj2 
    Private cSayObj2    := 'Banco'  
    //objeto3 
    Private oGetObj3 
    Private xGetObj3    := Space(3) 
    //objeto4 
    Private oSayObj4 
    Private cSayObj4    := 'Agencia'  
    //objeto5 
    Private oGetObj5 
    Private xGetObj5    := Space(10) 
    //objeto6 
    Private oSayObj6 
    Private cSayObj6    := 'Dígito Ag.'  
    //objeto7 
    Private oGetObj7 
    Private xGetObj7    := Space(10) 
    //objeto8 
    Private oSayObj8 
    Private cSayObj8    := 'Conta'  
    //objeto9 
    Private oSayObj9 
    Private cSayObj9    := 'Dígito Cc.'  
    //objeto10 
    Private oSayObj10 
    Private cSayObj10    := 'Nome Bco'  
    //objeto11 
    Private oGetObj11 
    Private xGetObj11    := Space(10) 
    //objeto12 
    Private oGetObj12 
    Private xGetObj12    := Space(10) 
    //objeto13 
    Private oGetObj13 
    Private xGetObj13    := Space(50) 
    //objeto14 
    Private oBtnObj14 
    Private cBtnObj14    := 'Confirma'  
    Private bBtnObj14    := {|| fSaveBco(), oDialogPvt:End()}  
    //objeto15 
    Private oBtnObj15 
    Private cBtnObj15    := 'Cancela'  
    Private bBtnObj15    := {|| oDialogPvt:End()}  
    
    //Cria a dialog
    oDialogPvt := TDialog():New(0, 0, nJanAltura, nJanLargur, cJanTitulo, , , , , , nCorFundo, , , lDimPixels)
    
        //objeto2 - usando a classe TSay
        nObjLinha := 5
        nObjColun := 13
        nObjLargu := 28
        nObjAltur := 6
        oSayObj2  := TSay():New(nObjLinha, nObjColun, {|| cSayObj2}, oDialogPvt, /*cPicture*/, oFontPadrao, , , , lDimPixels, /*nClrText*/, /*nClrBack*/, nObjLargu, nObjAltur, , , , , , /*lHTML*/)

        //objeto3 - usando a classe TGet
        nObjLinha := 15
        nObjColun := 13
        nObjLargu := 50
        nObjAltur := 10
        oGetObj3  := TGet():New(nObjLinha, nObjColun, {|u| Iif(PCount() > 0 , xGetObj3 := u, xGetObj3)}, oDialogPvt, nObjLargu, nObjAltur, /*cPict*/, /*bValid*/, /*nClrFore*/, /*nClrBack*/, oFontPadrao, , , lDimPixels)
        //oGetObj3:cPlaceHold := 'Digite aqui um texto...'   //Texto que sera exibido no campo antes de ter conteudo
        oGetObj3:cF3        := 'SA6SWA' //Codigo da consulta padrao / F3 que sera habilitada
        //oGetObj3:bValid     := {|| fFuncaoVld()}           //Funcao para validar o que foi digitado
        //oGetObj3:lReadOnly  := .T.                         //Para permitir o usuario clicar mas nao editar o campo
        //oGetObj3:lActive    := .F.                         //Para deixar o campo inativo e o usuario nao conseguir nem clicar
        //oGetObj3:Picture    := '@!'                        //Mascara / Picture do campo

        //objeto4 - usando a classe TSay
        nObjLinha := 5
        nObjColun := 70
        nObjLargu := 28
        nObjAltur := 9
        oSayObj4  := TSay():New(nObjLinha, nObjColun, {|| cSayObj4}, oDialogPvt, /*cPicture*/, oFontPadrao, , , , lDimPixels, /*nClrText*/, /*nClrBack*/, nObjLargu, nObjAltur, , , , , , /*lHTML*/)

        //objeto5 - usando a classe TGet
        nObjLinha := 15
        nObjColun := 70
        nObjLargu := 50
        nObjAltur := 10
        oGetObj5  := TGet():New(nObjLinha, nObjColun, {|u| Iif(PCount() > 0 , xGetObj5 := u, xGetObj5)}, oDialogPvt, nObjLargu, nObjAltur, /*cPict*/, /*bValid*/, /*nClrFore*/, /*nClrBack*/, oFontPadrao, , , lDimPixels)
        //oGetObj5:cPlaceHold := 'Digite aqui um texto...'   //Texto que sera exibido no campo antes de ter conteudo
        //oGetObj5:cF3        := 'Codigo da consulta padrao' //Codigo da consulta padrao / F3 que sera habilitada
        //oGetObj5:bValid     := {|| fFuncaoVld()}           //Funcao para validar o que foi digitado
        oGetObj5:lReadOnly  := .T.                         //Para permitir o usuario clicar mas nao editar o campo
        //oGetObj5:lActive    := .F.                         //Para deixar o campo inativo e o usuario nao conseguir nem clicar
        //oGetObj5:Picture    := '@!'                        //Mascara / Picture do campo

        //objeto6 - usando a classe TSay
        nObjLinha := 5
        nObjColun := 128
        nObjLargu := 28
        nObjAltur := 9
        oSayObj6  := TSay():New(nObjLinha, nObjColun, {|| cSayObj6}, oDialogPvt, /*cPicture*/, oFontPadrao, , , , lDimPixels, /*nClrText*/, /*nClrBack*/, nObjLargu, nObjAltur, , , , , , /*lHTML*/)

        //objeto7 - usando a classe TGet
        nObjLinha := 15
        nObjColun := 128
        nObjLargu := 50
        nObjAltur := 10
        oGetObj7  := TGet():New(nObjLinha, nObjColun, {|u| Iif(PCount() > 0 , xGetObj7 := u, xGetObj7)}, oDialogPvt, nObjLargu, nObjAltur, /*cPict*/, /*bValid*/, /*nClrFore*/, /*nClrBack*/, oFontPadrao, , , lDimPixels)
        //oGetObj7:cPlaceHold := 'Digite aqui um texto...'   //Texto que sera exibido no campo antes de ter conteudo
        //oGetObj7:cF3        := 'Codigo da consulta padrao' //Codigo da consulta padrao / F3 que sera habilitada
        //oGetObj7:bValid     := {|| fFuncaoVld()}           //Funcao para validar o que foi digitado
        oGetObj7:lReadOnly  := .T.                         //Para permitir o usuario clicar mas nao editar o campo
        //oGetObj7:lActive    := .F.                         //Para deixar o campo inativo e o usuario nao conseguir nem clicar
        //oGetObj7:Picture    := '@!'                        //Mascara / Picture do campo

        //objeto8 - usando a classe TSay
        nObjLinha := 30
        nObjColun := 13
        nObjLargu := 28
        nObjAltur := 9
        oSayObj8  := TSay():New(nObjLinha, nObjColun, {|| cSayObj8}, oDialogPvt, /*cPicture*/, oFontPadrao, , , , lDimPixels, /*nClrText*/, /*nClrBack*/, nObjLargu, nObjAltur, , , , , , /*lHTML*/)

        //objeto9 - usando a classe TSay
        nObjLinha := 30
        nObjColun := 70
        nObjLargu := 28
        nObjAltur := 9
        oSayObj9  := TSay():New(nObjLinha, nObjColun, {|| cSayObj9}, oDialogPvt, /*cPicture*/, oFontPadrao, , , , lDimPixels, /*nClrText*/, /*nClrBack*/, nObjLargu, nObjAltur, , , , , , /*lHTML*/)

        //objeto10 - usando a classe TSay
        //nObjLinha := 50
        //nObjColun := 13
        //nObjLargu := 28
        //nObjAltur := 9
        //oSayObj10  := TSay():New(nObjLinha, nObjColun, {|| cSayObj10}, oDialogPvt, /*cPicture*/, oFontPadrao, , , , lDimPixels, /*nClrText*/, /*nClrBack*/, nObjLargu, nObjAltur, , , , , , /*lHTML*/)

        //objeto11 - usando a classe TGet
        nObjLinha := 40
        nObjColun := 13
        nObjLargu := 50
        nObjAltur := 10
        oGetObj11  := TGet():New(nObjLinha, nObjColun, {|u| Iif(PCount() > 0 , xGetObj11 := u, xGetObj11)}, oDialogPvt, nObjLargu, nObjAltur, /*cPict*/, /*bValid*/, /*nClrFore*/, /*nClrBack*/, oFontPadrao, , , lDimPixels)
        //oGetObj11:cPlaceHold := 'Digite aqui um texto...'   //Texto que sera exibido no campo antes de ter conteudo
        //oGetObj11:cF3        := 'Codigo da consulta padrao' //Codigo da consulta padrao / F3 que sera habilitada
        //oGetObj11:bValid     := {|| fFuncaoVld()}           //Funcao para validar o que foi digitado
        oGetObj11:lReadOnly  := .T.                         //Para permitir o usuario clicar mas nao editar o campo
        //oGetObj11:lActive    := .F.                         //Para deixar o campo inativo e o usuario nao conseguir nem clicar
        //oGetObj11:Picture    := '@!'                        //Mascara / Picture do campo

        //objeto12 - usando a classe TGet
        nObjLinha := 40
        nObjColun := 70
        nObjLargu := 50
        nObjAltur := 10
        oGetObj12  := TGet():New(nObjLinha, nObjColun, {|u| Iif(PCount() > 0 , xGetObj12 := u, xGetObj12)}, oDialogPvt, nObjLargu, nObjAltur, /*cPict*/, /*bValid*/, /*nClrFore*/, /*nClrBack*/, oFontPadrao, , , lDimPixels)
        //oGetObj12:cPlaceHold := 'Digite aqui um texto...'   //Texto que sera exibido no campo antes de ter conteudo
        //oGetObj12:cF3        := 'Codigo da consulta padrao' //Codigo da consulta padrao / F3 que sera habilitada
        //oGetObj12:bValid     := {|| fFuncaoVld()}           //Funcao para validar o que foi digitado
        oGetObj12:lReadOnly  := .T.                         //Para permitir o usuario clicar mas nao editar o campo
        //oGetObj12:lActive    := .F.                         //Para deixar o campo inativo e o usuario nao conseguir nem clicar
        //oGetObj12:Picture    := '@!'                        //Mascara / Picture do campo

        //objeto13 - usando a classe TGet
        nObjLinha := 57
        nObjColun := 13
        nObjLargu := 150
        nObjAltur := 10
        oGetObj13  := TGet():New(nObjLinha, nObjColun, {|u| Iif(PCount() > 0 , xGetObj13 := u, xGetObj13)}, oDialogPvt, nObjLargu, nObjAltur, /*cPict*/, /*bValid*/, /*nClrFore*/, /*nClrBack*/, oFontPadrao, , , lDimPixels)
        //oGetObj13:cPlaceHold := 'Digite aqui um texto...'   //Texto que sera exibido no campo antes de ter conteudo
        //oGetObj13:cF3        := 'Codigo da consulta padrao' //Codigo da consulta padrao / F3 que sera habilitada
        //oGetObj13:bValid     := {|| fFuncaoVld()}           //Funcao para validar o que foi digitado
        oGetObj13:lReadOnly  := .T.                         //Para permitir o usuario clicar mas nao editar o campo
        //oGetObj13:lActive    := .F.                         //Para deixar o campo inativo e o usuario nao conseguir nem clicar
        //oGetObj13:Picture    := '@!'                        //Mascara / Picture do campo

        //objeto14 - usando a classe TButton
        nObjLinha := 75
        nObjColun := 55
        nObjLargu := 50
        nObjAltur := 15
        oBtnObj14  := TButton():New(nObjLinha, nObjColun, cBtnObj14, oDialogPvt, bBtnObj14, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

        //objeto15 - usando a classe TButton
        nObjLinha := 75
        nObjColun := 110
        nObjLargu := 50
        nObjAltur := 15
        oBtnObj15  := TButton():New(nObjLinha, nObjColun, cBtnObj15, oDialogPvt, bBtnObj15, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

    
    //Ativa e exibe a janela
    oDialogPvt:Activate(, , , lCentraliz, , , bBlocoIni)
    
    FWRestArea(aArea)
Return


Static Function fSaveBco()

	RecLock('SWA',.F.)
	SWA->WA_XBCO   := xGetObj3
	SWA->WA_XAGENCI:= xGetObj5
	SWA->WA_XDVAGE := xGetObj7
	SWA->WA_XNUMCOM:= xGetObj11
	SWA->WA_XDVCTA := xGetObj12
	SWA->WA_XNOMBCO:= xGetObj13
	SWA->(MsUnlock())

	MsgInfo("Banco salvo com sucesso!", '[SWABLQ]')

Return
