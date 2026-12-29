#INCLUDE "Protheus.ch"
#INCLUDE "TopConn.ch"
#INCLUDE "TBICONN.CH"
#include "rwmake.ch"
#include "TOTVS.ch"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
//#INCLUDE "Eicsi400.ch"
#INCLUDE "AvPrint.ch"
#INCLUDE "FWBROWSE.CH"
#INCLUDE "FWFILTER.CH"
#INCLUDE "FWMVCDEF.CH"

#DEFINE _cEol CHR(13)+CHR(10)  //final de linha
//-------------------------------------------------------------------
/*/{Protheus.doc} ZCOMF029
Reestruturação montar tela de Histórico do Pedido de Compras 
@author     A.Carlos
@since 		21/10/2020
@param     	_aParam - Com informações paramb do MT120TEL
@return    	Logico
@project    CAOA
@menu       Nao Informado
@version 	1.0
@obs        Chamado pelo Ponto de Entrada MT120TEL
@history    
/*/
//-------------------------------------------------------------------
User Function ZCOMF029(_aParam)
	Local _oCourierNw	:= TFont():New("Courier New",,,,.F.,,,,.F.,.F.)
	Local _oNewDialog   
	Local _aPosGet      
	Local _nOpcx        
	Local _nSalta 		
	Local _nCont  		
	Local _nCol  		
	Local _nLin
	Local _nPos
	Local _cTela    := " "
    Local _lObrigSlt := GetNewPar("MV_COBRSLT" ,.F.)

    Local oEstEnt
    Local oMunEnt
    Local oMunDsc
    Local oPanelInf 
    Local oNomRec
    Local oMailRe
    Local oRecFon
    Local oMemReq
    Local oMemCot
    Local oXFORMAI
    Local oXREQMAI
    Local oMemo    
    Local oObscmp  
    Local oXobsCom 
    Local oPrcNet
    Local oIncoter
    Local oIncObs
    Local oEmElabora
    Local oCriadoPor
	Local _bXTPIMPGWhen 
	//Local aTpReq    := {'Item 1','Item 2','Item 3','Item 4'}
    Local aArea         As Array

    Public cC7_SC_XTPREQ := Space(4) //ou "ZRNF"
    Public cC7_XPRCNET   := "2" //"1-Sim"

	Public cC7_SCOM 	:= Space(10)
	Public cC7_SFOR 	:= Space(10)
	Public cC7_XOCOM    := Space(10)
    Public cC7_XREQMAI   := Iif(INCLUI,UsrRetMail(RetCodUsr()),Space(10/*300*/))
    Public cC7_XFORMAI   := Space(10)
	Public cC7_XTPREQ   := space(04)
	Public cC7_XTPRE2   := space(04)
	Public cC7_XFCA     := space(01)

    Public cC7_XOBREQ 	 := Space(10)
    Public cC7_XOBCOT 	 := Space(10)
    Public cC7_ENDENT    := Space(60) 
    Public cC7_COMPENT   := Space(25)
    Public cC7_BAIRENT   := Space(35)
    Public cC7_ESTENT    := Space(2)
    Public cC7_CODMUN    := Space(5)
    Public cC7_CEPENT    := Space(8)
    Public cC7_CIDENT    := SpacE(60)

    Public cC7_XCODREQ   := Space(6)
    Public cC7_XREQUIS 	 := Space(30) //UsrRetName(RetCodUsr())  
    Public cC7_XMAILRE   := Space(60) //Space(300)
    Public cC7_XREQFON 	 := Space(15)
    Public cC7_INCOTER   := Space(03)
    Public cC7_XOBSINC   := Space(35)
    Public cC7_XSTAT2    := Space(1)
    Public cC7_XYLELG    := Space(40)
// ** CAOA - COM - VARIAVEIS PARA DADOS COMPLEMENTARES - ROTINA ZCOMF003 - GAP COM007/001

    //ID 150 - Quando cópia preencher o campo C7_GRUPCOM com o Grupo de Compras do usuário logado
    If lCop
        AtuGrpComp()
    EndIf

Begin Sequence
	
	If _aParam == Nil .or. LEN(_aParam) < 4
		Break
	Endif

 	_oNewDialog   := _aParam[1]
	_aPosGet      := _aParam[2]
	_nOpcx        := _aParam[4]
    _bXTPIMPGWhen   := { ||  (_nOpcx == 3 .Or. lCop) .Or. _nOpcx == 4} //inclusão OU cópia OU alteração

	If INCLUI
		cC7_XCODREQ := RetCodUsr()
		cC7_XREQUIS := UsrFullName(cC7_XCODREQ)
		cC7_XMAILRE := U_PGETMAIL(1)
		cC7_XREQFON := U_PGETMAIL(2)
        //Id 503 - Apresentar criador do pedido
        If SC7->(FieldPos("C7_XYLELG")) > 0
            cC7_XYLELG  := UsrFullName(RetCodUsr())
        EndIf		
	EndIf

    //CASO NÃO SEJA INCLUSAO
	If !INCLUI .Or. (INCLUI .And. lCop)
        If SC7->(FieldPos("C7_XOBSREQ")) > 0
        	cC7_XOBREQ := SC7->C7_XOBSREQ
		Endif
        If SC7->(FieldPos("C7_XOBSCOT")) > 0
        	cC7_XOBCOT := SC7->C7_XOBSCOT  
		Endif
    	If SC7->(FieldPos("C7_XOBSCOM")) > 0
        	cC7_SCOM := SC7->C7_XOBSCOM  
		Endif
        If SC7->(FieldPos("C7_XOBSFOR")) > 0
        	cC7_SFOR := SC7->C7_XOBSFOR             
		Endif
		If SC7->(FieldPos("C7_XOBSTST")) > 0
        	cC7_XOCOM := SC7->C7_XOBSTST             
		Endif
		If SC7->(FieldPos("C7_XREQMAI")) > 0
        	cC7_XREQMAI := SC7->C7_XREQMAI             
		Endif
		If SC7->(FieldPos("C7_XFORMAI")) > 0
            // 1. Inclusão = Mantém em branco
            // 2. Cópia = obtém do pedido original, caso esteja vazio, busca do fornecedor
            // 3. Alteração/Exclusão/Visualização = mantém o que está preenchido
            If INCLUI 
                cC7_XFORMAI := IIf(lCop, SC7->C7_XFORMAI, "")
            Else
                cC7_XFORMAI := SC7->C7_XFORMAI
            EndIf
            // Ajuste - Eduardo Granado - 25/06/2026
            // MIT031 - Preenche automaticamente o e-mail do fornecedor caso esteja vazio
            // Não preenche em visualização/Exclusão para não mostrar informações não gravadas no banco
            If Altera .Or. Inclui
                cC7_XFORMAI := CAOAFORMAIL()
            EndIf
		Endif
		If SC7->(FieldPos("C7_XTPPED")) > 0
       		cC7_XTPREQ := SC7->C7_XTPPED          
		Endif
        If SC7->(FieldPos("C7_XFCA")) > 0
        	   cC7_XFCA := SC7->C7_XFCA          
		Endif

		If SC7->(FieldPos("C7_XSOL")) > 0
   	    	cC7_XCODREQ := SC7->C7_XSOL 
 	   	Endif
		If SC7->(FieldPos("C7_XREQUIS")) > 0
   	    	cC7_XREQUIS := SC7->C7_XREQUIS 
 	   	Endif
   		If SC7->(FieldPos("C7_XMAILRE")) > 0 //novo
     	   cC7_XMAILRE := SC7->C7_XMAILRE  
		EndIf
   		If SC7->(FieldPos("C7_XREQFON")) > 0
     	   cC7_XREQFON := SC7->C7_XREQFON  
		EndIf

        If SC7->(FieldPos("C7_ENDENT")) > 0
			cC7_ENDENT := SC7->C7_ENDENT
		Endif
		If SC7->(FieldPos("C7_COMPENT")) > 0
			cC7_COMPENT := SC7->C7_COMPENT
		Endif
		If SC7->(FieldPos("C7_BAIRENT")) > 0
			cC7_BAIRENT := SC7->C7_BAIRENT
		Endif
		If SC7->(FieldPos("C7_ESTENT")) > 0
			cC7_ESTENT := SC7->C7_ESTENT
		Endif
		If SC7->(FieldPos("C7_CEPENT")) > 0
			cC7_CEPENT := SC7->C7_CEPENT
		Endif
		If SC7->(FieldPos("C7_CODMUN")) > 0
			cC7_CODMUN := SC7->C7_CODMUN
		Endif
		If SC7->(FieldPos("C7_CIDENT")) > 0
			cC7_CIDENT := SC7->C7_CIDENT
		Endif
        If SC7->(FieldPos("C7_INCOTER")) > 0
        	cC7_INCOTER := SC7->C7_INCOTER             
		Endif
        If SC7->(FieldPos("C7_XOBSINC")) > 0
        	cC7_XOBSINC := SC7->C7_XOBSINC            
		Endif
        If SC7->(FieldPos("C7_XSTATU2")) > 0
            cC7_XSTAT2 := IIf(lCop, "1", IIf(SC7->C7_XSTATU2 == "1", "1", "2"))
        EndIf
        //Id 503 - Apresentar criador do pedido
        If SC7->(FieldPos("C7_XYLELG")) > 0
            //Se for cópia coloca o nome do usuário atual, não o original do pedido
            //Durante visualização/alteração/deleção pega o campo preenchido
            If lCop
                cC7_XYLELG := UsrFullName(RetCodUsr())
            ElseIf !(Empty(SC7->C7_XYLELG)) 
                cC7_XYLELG := UsrFullName(SC7->C7_XYLELG)
            Else
                aArea := SY1->(GetArea())
                If Empty(cC7_XYLELG := UsrFullName(Posicione("SY1", 01, FwXFilial("SY1", SC7->C7_FILIAL) + SC7->C7_COMPRA, "Y1_USER")))
                    cC7_XYLELG := "Usuário Não Encontrado"
                EndIf
                RestArea(aArea)
            EndIf
        EndIf
	Endif

	_nCol  := Len(_aPosGet[1])+1  //pega o tamanho definido pelo padrão acrescentar a proxia
	_nCont := 1   				  //Primeira coluna de impressão a linha
    For _nPos := 1 To 8
		//forço quebrar para a primeira linha neste ponto ex xreqemai
		If _nPos >= 7
			_nCont := 1
		EndIf
		aadd(_aPosGet[1],_aPosGet[1,_nCont])
		aadd(_aPosGet[1],_aPosGet[1,_nCont+1])
		_nCont += 2
	Next

  	IF FunName() = "MATA121" 
        _cTela := "P.C."
    ELSEIF FunName() = "MATA122"
	    _cTela := " A.E."
	ENDIF

    @ 062, _aPosGet[1,08] - 012 SAY 'Tp Pedido' PIXEL SIZE 50,10 Of _oNewDialog  
    IF _cTela == "P.C."
       @ 061, _aPosGet[1,09]-2.5 MSGET  cC7_XTPREQ  PICTURE "@!" Valid /*Empty(cC7_XTPREQ) .Or.*/ (cC7_XTPREQ == "ZRNF" .OR. cC7_XTPREQ == cC7_SC_XTPREQ .Or. Empty(cC7_SC_XTPREQ)) .And. (Empty(cC7_XTPREQ) .Or. (u_FVALTPO("PC",cC7_XTPREQ,"", _nOpcx, lcop) .AND. ExistCpo("Z06"))) F3 "Z06PC"   SIZE 80, 08  WHEN Eval(_bXTPIMPGWhen)  Of _oNewDialog PIXEL //FONT _oCourierNw 
    ELSE
       @ 061, _aPosGet[1,09]-2.5 MSGET  cC7_XTPREQ  PICTURE "@!" Valid /*Empty(cC7_XTPREQ) .Or.*/ (cC7_XTPREQ == "ZRNF" .OR. cC7_XTPREQ == cC7_SC_XTPREQ .Or. Empty(cC7_SC_XTPREQ)) .And. (Empty(cC7_XTPREQ) .Or. (u_FVALTPO("AE",cC7_XTPREQ,"", _nOpcx, lcop) .AND. ExistCpo("Z06"))) F3 "Z06PC"   SIZE 80, 08  WHEN Eval(_bXTPIMPGWhen)  Of _oNewDialog PIXEL //FONT _oCourierNw 
    ENDIF
		
    @ 062, _aPosGet[1,11]-52.5 SAY 'Preço Net' PIXEL SIZE 50,10 Of _oNewDialog  
    @ 061, _aPosGet[1,11]-16 MSCOMBOBOX oPrcNet VAR cC7_XPRCNET ITEMS {"1=Sim","2=Não"} Valid cC7_XPRCNET $ "12" SIZE 40, 08  WHEN Eval( _bXTPIMPGWhen ) Of _oNewDialog PIXEL //FONT _oCourierNw 

  	_nSalta := 15
	_nLin	:= 73

	// Cria objeto Scroll
	oScroll := TScrollArea():New(_oNewDialog,_nLin,3.5,_aposget[2][2]*.7,_aposget[1][11]*1.066) //
    //	oScroll:Align := CONTROL_ALIGN_ALLCLIENT
	_nLin	:= 1
	
	// Cria painel
	@ _nLin,000 MSPANEL oPanelInf OF oScroll SIZE _aposget[1][4]-_aposget[1][2]-5,(_aposget[1][4]-_aposget[1][2]-5)*1.05 COLOR CLR_HRED  //(_aposget[1][4]-_aposget[1][2]-5)*1.73
	
	// Define objeto painel como filho do scroll
	oScroll:SetFrame( oPanelInf )

	@ _nLin, _aPosGet[1,1]-3.5 	SAY 'End.de Entrega' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGET cC7_ENDENT  PICTURE "@!" PIXEL SIZE 120,10 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Complemento' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5 MSGET cC7_COMPENT PICTURE "@!" PIXEL SIZE 120,10 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	@ _nLin, _aPosGet[1,8]-15.5 SAY 'Bairro' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,9]-6   MSGET cC7_BAIRENT PICTURE "@!" PIXEL SIZE 70,10 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

    nTeste := 94.5
    nTeste2:= 56

    @ _nLin, _aPosGet[1,11]-nTeste  SAY 'Criado Por' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,11]-nTeste2  MSGET oCriadoPor VAR cC7_XYLELG PICTURE "@!" PIXEL SIZE 100,10 WHEN .F. Of oPanelInf

	_nLin += _nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'U.F.' PIXEL SIZE 30,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGET oEstEnt VAr cC7_ESTENT  PICTURE "@!" PIXEL SIZE 30,10 Valid (Vazio() .or. Iif(ExistCpo("SX5","12"+cC7_ESTENT),(cC7_CODMUN:=Space(5),oMunEnt:Refresh(),cC7_CIDENT:=Space(60),oMunDsc:Refresh(),.T.),.F.)) F3 "12" WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Municipio' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5 MSGET oMunEnt Var cC7_CODMUN PICTURE "@!" PIXEL SIZE 30,10 F3 "CC2_C7" WHEN !Empty(cC7_ESTENT) .And. Eval( _bXTPIMPGWhen ) VAlid(VAzio() .Or. Iif(ExistCpo("CC2",cC7_ESTENT+cC7_CODMUN,1),(cC7_CIDENT:=CC2->CC2_MUN,oMunDsc:Refresh(),.T.),.F.) .And.Eval( _bXTPIMPGWhen ) ) Of oPanelInf
	@ _nLin, _aPosGet[1,4]+33.5 MSGET oMunDsc Var cC7_CIDENT PICTURE "@!" PIXEL SIZE 60,10 F3 WHEN .F. Of oPanelInf

	@ _nLin, _aPosGet[1,8]-15.5 SAY 'CEP' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,9]-6   MSGET cC7_CEPENT PICTURE "@!" PIXEL SIZE 60,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	_nLin += _nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Cod. Req./Receb.' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGET cC7_XCODREQ PICTURE "@!"  Valid (Iif(VldCodRq(),(oNomRec:Refresh(),oMailRe:Refresh(),oRecFon:Refresh(),.T.),.F.)) PIXEL SIZE 60,10 WHEN Eval( _bXTPIMPGWhen ) F3 Iif(_lObrigSlt,"SAI","USR") Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Nome Requis./Recebedor' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5 MSGET oNomRec Var cC7_XREQUIS PICTURE "@!" Valid !Empty(cC7_XREQUIS) PIXEL SIZE 120,10   WHEN Eval( _bXTPIMPGWhen ).And.Empty(cC7_XCODREQ) Of oPanelInf

	@ _nLin, _aPosGet[1,8]-15.5 SAY 'E-Mail/Tel. Req./Receb.' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,9]-6    MSGET oMailRe VAr cC7_XMAILRE PICTURE "@!" Valid (Empty(cC7_XMAILRE) .or. IsEmail(cC7_XMAILRE)) PIXEL SIZE 80,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf
	@ _nLin, _aPosGet[1,9]+76   MSGET oRecFon Var cC7_XREQFON PICTURE "@R (99) 99999-9999" Valid !Empty(cC7_XREQFON) .and. Len(AllTrim(cC7_XREQFON)) >= 10 PIXEL SIZE 55,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	_nLin += _nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Incoterm' PIXEL SIZE 50,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGet oIncoter VAR cC7_INCOTER PICTURE "@!" F3 "DB6" Valid _vIncoter() PIXEL SIZE 50,10  WHEN Eval ( _bXTPIMPGWhen ) Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Obs. Incoterm' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5 MSGet oIncObs VAR cC7_XOBSINC PICTURE "@!" PIXEL SIZE 90,10  WHEN Eval ( _bXTPIMPGWhen ) Of oPanelInf	
    
    @ _nLin, _aPosGet[1,8]-15.5 SAY "Em Elaboração?" PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,9]-6    MSCOMBOBOX oEmElabora VAR cC7_XSTAT2 ITEMS {"1=Sim","2=Não"} Valid cC7_XSTAT2 $ "12" PIXEL SIZE 80,10 WHEN .F. Of oPanelInf

    _nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'E-Mail Fornecedor' PIXEL SIZE 50,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get oXFORMAI VAR cC7_XFORMAI MEMO SIZE 600, 26.5 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf PIXEL FONT _oCourierNw 

	_nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'E-Mail Solicitação' PIXEL SIZE 50,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get oXREQMAI VAR cC7_XREQMAI MEMO SIZE 600, 26.5 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf PIXEL FONT _oCourierNw 

	_nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Obs. Geral S.C.' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get oMemReq VAR cC7_XOBREQ  MEMO SIZE 600,  26.5 WHEN .F. Of oPanelInf PIXEL FONT _oCourierNw 

	_nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Obs. Geral Cotação' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get oMemCot VAR cC7_XOBCOT  MEMO SIZE 600,  26.5 WHEN .F. Of oPanelInf PIXEL FONT _oCourierNw 

	_nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Obs. Geral Pedido' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get oMemo VAR cC7_SCOM  MEMO SIZE 600,  26.5 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf PIXEL FONT _oCourierNw 

	_nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Obs. para o Fornec.' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get oObscmp VAR cC7_SFOR  MEMO SIZE 600,  26.5 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf PIXEL FONT _oCourierNw 

	_nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Obs. Compras' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get oXobsCom VAR cC7_XOCOM  MEMO SIZE 600,  26.5 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf PIXEL FONT _oCourierNw 
	
End Sequence
Return .T.

/*
===========================================================================================================
Programa.:              MT120OK_PE
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              06/07/2020
Descricao / Objetivo:   Chamada pelo PE MT120OK_PE para validação dos e-mails de fornecedor informados no PC         
============================================================================================================
*/
User Function ZCF29PCVD()
Local _lRet := .T.
Local _aMsg := {}
Local _cMsg
Local _nPos
Local nI	  := 1
Local aEmails := {}

Begin Sequence

    If INCLUI .Or. ALTERA

        If Type("cC7_XREQMAI") == "C"
            If Empty(cC7_XREQMAI) 
                Aadd(_aMsg,"Email do requisitante não informado !")
            Else			
                aEmails := StrTokArr(cC7_XREQMAI, ";")
                For nI := 1 To Len(aEmails)
                    If !IsEmail(aEmails[nI])                                                                   
                        Aadd(_aMsg,"Email do requisitante não esta correto !")
                    EndIf
                Next nI
            Endif
        Endif
        If Type("cC7_XFORMAI") == "C"
            If Empty(cC7_XFORMAI) 
                Aadd(_aMsg,"Email do fornecedor não informado !")
            Else			
                aEmails := StrTokArr(cC7_XFORMAI, ";")
                For nI := 1 To Len(aEmails)
                    If !IsEmail(aEmails[nI])                                                                   
                        Aadd(_aMsg,"Email do fornecedor não esta correto !")
                    EndIf
                Next nI
            Endif
        Endif
    EndIf

End Sequence
//Cso ocarro erros
If Len(_aMsg) > 0    
    _lRet := .F.
    _cMsg := ""
    For _nPos := 1 To Len(_aMsg)
        _cMsg += _aMsg[_nPos] +_cEol
    Next
    Msgalert(_cMsg)
Endif
Return _lRet

/*
=========================================================================================================
Programa.:              ZCF029PCGR
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              06/07/2020
Descricao / Objetivo:   Chamada pelo PE MT120FIM para gravação dos e-mails de fornecedor informados no PC         
==========================================================================================================
*/
User Function ZCF029PCGR()

    /* CAmpos adicionados no PE MTA120G2.PRW através do fonte ZCOMF028.PRW

    Local aAreaSC7  := SC7->( GetArea() )
    Local cNumPC    := SC7->C7_NUM


    Begin Sequence
        SC7->( DbSetOrder(1) )
        If SC7->( DbSeek( FWxFilial("SC7") + cNumPC) )
            While SC7->( !EOF() ) .And. cNumPC == SC7->C7_NUM

                RecLock("SC7",.F.)

                If SC7->(FieldPos("C7_XOBSREQ")) > 0
                    SC7->C7_XOBSREQ := cC7_XOBREQ
                Endif
                If SC7->(FieldPos("C7_XOBSCOT")) > 0
                    SC7->C7_XOBSCOT := cC7_XOBCOT  
                Endif
                If SC7->(FieldPos("C7_XOBSCOM")) > 0
                    SC7->C7_XOBSCOM := cC7_SCOM 
                Endif
                If SC7->(FieldPos("C7_XOBSFOR")) > 0
                    SC7->C7_XOBSFOR := cC7_SFOR         
                Endif
                If SC7->(FieldPos("C7_XOBSTST")) > 0
                    SC7->C7_XOBSTST := cC7_XOCOM             
                Endif
                If SC7->(FieldPos("C7_XREQMAI")) > 0
                    SC7->C7_XREQMAI := cC7_XREQMAI             
                Endif
                If SC7->(FieldPos("C7_XFORMAI")) > 0
                    SC7->C7_XFORMAI := cC7_XFORMAI             
                Endif
                If SC7->(FieldPos("C7_XTPPED")) > 0
                    SC7->C7_XTPPED     := cC7_XTPREQ
                Endif
                //If SC7->(FieldPos("C7_XFCA")) > 0
                //    SC7->C7_XFCA := cC7_XFCA          
                //Endif

                If SC7->(FieldPos("C7_XSOL")) > 0
                    SC7->C7_XSOL := cC7_XCODREQ
                Endif
                If SC7->(FieldPos("C7_XREQUIS")) > 0
                    SC7->C7_XREQUIS := cC7_XREQUIS
                Endif
                If SC7->(FieldPos("C7_XMAILRE")) > 0
                    SC7->C7_XMAILRE := cC7_XMAILRE
                EndIf
                If SC7->(FieldPos("C7_XREQFON")) > 0
                    SC7->C7_XREQFON := cC7_XREQFON 
                EndIf

                If SC7->(FieldPos("C7_ENDENT")) > 0
                    SC7->C7_ENDENT := cC7_ENDENT
                Endif
                If SC7->(FieldPos("C7_COMPENT")) > 0
                    SC7->C7_COMPENT := cC7_COMPENT
                Endif
                If SC7->(FieldPos("C7_BAIRENT")) > 0
                    SC7->C7_BAIRENT := cC7_BAIRENT
                Endif
                If SC7->(FieldPos("C7_ESTENT")) > 0
                    SC7->C7_ESTENT := cC7_ESTENT
                Endif
                If SC7->(FieldPos("C7_CEPENT")) > 0
                    SC7->C7_CEPENT := cC7_CEPENT
                Endif
                If SC7->(FieldPos("C7_CODMUN")) > 0
                    SC7->C7_CODMUN := cC7_CODMUN
                Endif
                If SC7->(FieldPos("C7_CIDENT")) > 0
                    SC7->C7_CIDENT := cC7_CIDENT
                Endif

                SC7->( MsUnLock() )
                
                SC7->( DbSkip() )
            EndDo
        EndIf
    End Sequence

    RestArea(aAreaSC7)
    */
Return Nil

/*
===========================================================================================
Programa.:              ZCF029EMAI
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              06/07/2020
Descricao / Objetivo:   Chamada pelo PE MT094END para envio de PC por e-mail após aprovação
===========================================================================================
*/
User Function ZCF029EMAI(cNumDoc As Character, cTipo As Character)

    Local aAreaSC7  := SC7->( GetArea() )
    Local aAreaSY1  := SY1->( GetArea() )
    Local aAreaSC1  := SC1->( GetArea() )
    Local aColsMail := {}
    Local aCCopMail := {}
    Local _aMatriz  := {}
    Local nX        := 1
    Local cFun      := Alltrim(Funname())
    Local lEnvAutWf := SuperGetMv("COA_WFAPVP",.F.,.T.) //Habilita o envio automatico do WF de aprvacao de pedido de compra
    Local cTipoAprov:= SuperGetMV("MV_APRIPPC", .F., "2") //1=Aprovação em duas etapas (IP + PC)/2=Aprovação apenas por IP (padrão)

    Private cPathInLocal  := GetTempPath()

    Default cNumDoc := SCR->CR_NUM
    Default cTipo   := SCR->CR_TIPO

    SY1->( DbSetOrder(1) )

    IF lEnvAutWf
        //Id 835 - Apenas enviar e-mail após a finalização da estratégia de aprovação
        //Quando cTipoAprov = "1" deve aprovar todos os itens IP + PC
        //Quando cTipoAprov = "2" deve aprovar todos os itens IP (não será gerado item PC)
        If (SCR->CR_TIPO == "PC" .And. cTipoAprov == "1") .OR. (SCR->CR_TIPO == "IP" .And. cTipoAprov == "2")
            //Chamado 156 - Verifica se é o ultimo nivel de aprovacao para enviar o email com o PDF/formalização do Pedido 
            If U_FGetNivel(SCR->CR_FILIAL, SCR->CR_NUM, SCR->CR_TIPO, SCR->CR_NIVEL)

                //Posiciona no registro correto
                SC7->(DbSetOrder(1))
                If SC7->(DbSeek(FwXFilial("SC7") + PadR(SCR->CR_NUM, TamSX3("C7_NUM")[1])))
                    //--Chamada da rotina de envio de pedido por e-mail
                    If SC7->C7_ORIGEM = "EICPO400"
                        //Monta os arrays para obter todos os e-mails referentes ao PC
                        U_F0150303(@aColsMail, @aCCopMail)

                        If !(Empty(aColsMail))
                            For nX := 1 To Len(aCCopMail)
                                AAdd(aColsMail, aCCopMail[nX])
                            Next nX
                
                            nRecJob := zSW2REC()
                            If nRecJob <> 0 .AND. SC7->C7_CONAPRO <> 'B'
                                StartJob("U_ZCOMR004",GetEnvServer(),.F.,,,,,,,,aColsMail,nRecJob,_aMatriz,cFun,.T.)
                    		EndIf
                		EndIf
                    Else
                        nRecJob := SC7->(RECNO())
                        If SC7->C7_CONAPRO <> 'B' .And. SC7->C7_CONAPRO <> 'R'

                            /* Chamado 000678
                              O Processo de notificação de emails/workflow foi movido para StartJob para ganho de performance 
                              e redução no tempo de espera em tela na rotina de aprovação de Documentos principalmente em pedidos 
                              com grande volume de itens. Manter este processo em StartJob com parametro lWait sempre .F. 
                            */

                            //U_ZCOMR001(,,,,,,,aColsMail,nRecJob,_aMatriz,cFun,.F.,.F.,aCCopMail,.F.)
                            StartJob("U_ZCOMR001",GetEnvServer(),.F.,,,,,,,,aColsMail,nRecJob,{cEmpAnt,cFilAnt},cFun,.F.,.F.,aCCopMail,.F.,cPathInLocal)
                        EndIf
                    EndIf
                EndIf
            EndIf
        EndIf
    EndIf

    RestArea(aAreaSC7)
    RestArea(aAreaSC1)
    RestArea(aAreaSY1)

Return

/*
=======================================================================================
Programa.:              zEmailUsr
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              06/07/2020
Descricao / Objetivo:   Retorna e-mail do usuario          
=======================================================================================
*/
Static Function zEmailUsr(cUserId)
    Local cQuery		:= ""
    Local cAliasTRB		:= GetNextAlias()
    Local cEmailUser    := ""

    Default cUserId     := ""

    cQuery += " SELECT USR_EMAIL FROM SYS_USR "   + CRLF
    cQuery += " WHERE D_E_L_E_T_ = ' '  "   + CRLF
    cQuery += " AND USR_ID = '" + cUserId + "' "    + CRLF
    cQuery += " ORDER BY USR_ID "   + CRLF

    cQuery := ChangeQuery(cQuery)

    // Executa a consulta.
    DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

    DbSelectArea((cAliasTRB))
    (cAliasTRB)->(dbGoTop())
    If (cAliasTRB)->(!EOF())
        cEmailUser := AllTrim( (cAliasTRB)->USR_EMAIL )
    EndIf
    (cAliasTRB)->(DbCloseArea())

Return cEmailUser


/*
=======================================================================================
Programa.:              zSW2REC
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              06/07/2020
Descricao / Objetivo:   Retorna e-mail do usuario          
=======================================================================================
*/
Static Function zSW2REC()
    Local cQuery		:= ""
    Local cAliasTRB		:= GetNextAlias()
    Local nRec          := 0
    
    cQuery += " SELECT SW2.R_E_C_N_O_ AS REC FROM "+ retSQLName("SW2") + " SW2 "   + CRLF
    cQuery += " WHERE SW2.W2_FILIAL  = '" + XFilial("SW2") + "' "   + CRLF
    cQuery += "   AND SW2.W2_PO_SIGA = '" + SC7->C7_NUM + "'"    + CRLF
    cQuery += "   AND SW2.D_E_L_E_T_ = ' ' "   + CRLF

    cQuery := ChangeQuery(cQuery)

    // Executa a consulta.
    DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

    DbSelectArea((cAliasTRB))
    (cAliasTRB)->(dbGoTop())

    If (cAliasTRB)->(!EOF())
        nRec := (cAliasTRB)->REC
    EndIf

    (cAliasTRB)->(DbCloseArea())

Return nRec

/*
=======================================================================================
Programa.:              CAOAFORMAIL
Autor...: Eduardo Granado
Data....: 25/06/2026
Descricao / Objetivo:   MIT031 - Preenche C7_XFORMAI automaticamente com o e-mail do fornecedor
Uso......:              ZCOMF029 / ZCF29PCVD
=======================================================================================
*/
Static Function CAOAFORMAIL()

    Local cMail := ""

    If Empty(AllTrim(cC7_XFORMAI))
        cMail := CAOAGETMAIL()
        If !Empty(cMail)
            cC7_XFORMAI := cMail
        EndIf
    EndIf

Return cC7_XFORMAI

/*
=======================================================================================
Programa.: CAOAGETMAIL
Autor...: Eduardo Granado
Data....: 25/06/2026
Descricao / Objetivo:   Identifica fornecedor/loja do PC e retorna e-mail do SA2
=======================================================================================
*/
Static Function CAOAGETMAIL()

    Local cFor     := ""
    Local cLoja    := ""
    Local cMail    := ""
    Local nPosFor  := 0
    Local nPosLoja := 0
    Local nLinha   := 0
    Local aArea    := {}
    Local nTamFor  := TamSX3("A2_COD")[1]
    Local nTamLoja := TamSX3("A2_LOJA")[1]

    // 1) Pedido posicionado em SC7
        If !Empty(SC7->C7_FORNECE)
            cFor  := SC7->C7_FORNECE
            cLoja := SC7->C7_LOJA
        EndIf
        
        nPosFor  := AScan(aHeader, {|x| AllTrim(x[2]) == "C7_FORNECE"})
        nPosLoja := AScan(aHeader, {|x| AllTrim(x[2]) == "C7_LOJA"})

        If nPosFor > 0 .And. nPosLoja > 0
            For nLinha := 1 To Len(aCols)
                If Len(aCols[nLinha]) >= nPosLoja .And. !Empty(aCols[nLinha][nPosFor])
                    cFor  := aCols[nLinha][nPosFor]
                    cLoja := aCols[nLinha][nPosLoja]
                    Exit
                EndIf
            Next nLinha
        EndIf

    // 3) Busca e-mail no SA2
    If Empty(AllTrim(cFor)) .Or. Empty(AllTrim(cLoja)) .Or. Select("SA2") == 0
        Return ""
    EndIf

    aArea := {SA2->(GetArea()), GetArea()}

    SA2->(DbSetOrder(1)) // A2_FILIAL + A2_COD + A2_LOJA

    If SA2->(DbSeek(xFilial("SA2") + PadR(AllTrim(cFor), nTamFor) + PadR(AllTrim(cLoja), nTamLoja)))
        If SA2->(FieldPos("A2_EMAIL")) > 0
            cMail := AllTrim(SA2->A2_EMAIL)
        EndIf
    EndIf

    AEval(aArea, {|x| FwRestArea(x)})

Return cMail

/*
=====================================================================================
Programa.:              VldCodRq		
Autor....:              CAOA - Sandro Ferreira 
Data.....:              16/05/2022
Descricao / Objetivo:   Funcao para validação dos tipos de documentos
Doc. Origem:           
Solicitante:            Julia
Uso......:              CAOA Montadora.
Obs......:              Função para validar os campos digitados
=====================================================================================
*/
Static Function VldCodRq()

Local lRet := .F.
Local _lObrigSlt := GetNewPar("MV_COBRSLT",.F.)

If _lObrigSlt
	If ExistCpo("SAI",cC7_XCODREQ,2)
		lRet := .T.
		cC7_XREQUIS := UsrFullName(cC7_XCODREQ)
		cC7_XMAILRE := U_PGETMAIL(1)
		cC7_XREQFON := U_PGETMAIL(2)
	EndIf
Else
	If Empty(cC7_XCODREQ)
		lRet := .T.
		cC7_XREQUIS := Space(30)
		cC7_XMAILRE := Space(60)
		cC7_XREQFON := Space(15)		
	Else
		If UsrExist(cC7_XCODREQ)
			lRet := .T.
			cC7_XREQUIS := UsrFullName(cC7_XCODREQ)
			cC7_XMAILRE := U_PGETMAIL(1)
			cC7_XREQFON := U_PGETMAIL(2)
		Endif
	EndIf
EndIf

Return(lRet)

/*
=====================================================================================
Programa.:              FVALTPO		
Autor....:              CAOA - Sandro Ferreira 
Data.....:              16/05/2022
Descricao / Objetivo:   Funcao para validação dos tipos de documentos
Doc. Origem:           
Solicitante:            Julia
Uso......:              CAOA Montadora.
Obs......:              Função para validar os campos digitados
=====================================================================================
*/
User FUNCTION PGETMAIL(nTipoDd) //1-email; 2-telefone

Local cRet := ""

SAI->(dbSetORder(2))
SAI->(dbSeek(xFilial("SAI")+cC7_XCODREQ))
While SAI->(!Eof()) .And. SAI->(AI_FILIAL+AI_USER)==xFIlial("SAI")+cC7_XCODREQ
	If Empty(cRet)
		If nTipoDd == 1 .And. !Empty(SAI->AI_XMAILRE)
			cRet := SAI->AI_XMAILRE
		EndIf
		If nTipoDd == 2 .And. !Empty(SAI->AI_XRECFON)
			cRet := SAI->AI_XRECFON
		EndIf
	EndIf
	SAI->(dbSkip())
EndDo

If Empty(cRet)
	If nTipoDd == 1
		cRet := UsrRetMail(cC7_XCODREQ)
		If Empty(cRet)
			cRet := Space(60)
		EndIf
	Else
		cRet := Space(15)
	EndIf
EndIf

Return(cRet)

/*/{Protheus.doc} AtuGrpComp
Atualiza código e grupo do comprador conforme solicitado via ID 150.

@type   Static Function
@author Rafael Riego
@since  02/09/2025
/*/
Static Function AtuGrpComp()

    Local cQuerySY1     As Character
    Local nLinha        As Numeric
    Local nPosCompra    As Numeric
    Local nRecnoSY1     As Numeric

    aArea       := {SY1->(GetArea()), GetArea()}
    nPosCompra  := AScan(aHeader, {|header| AllTrim(header[2]) == "C7_COMPRA"})

    cQuerySY1 := " SELECT SY1.R_E_C_N_O_ RECNO "
    cQuerySY1 += " FROM " + RetSQLName("SY1") + " SY1 "
    cQuerySY1 += " WHERE SY1.Y1_FILIAL = ? "
    cQuerySY1 +=   " AND SY1.Y1_USER = ? "
    cQuerySY1 +=   " AND SY1.D_E_L_E_T_ = ? "
    cQuerySY1 := ChangeQuery(cQuerySY1)

    //Se encontrar o usuário logado como comprador
    If (nRecnoSY1 := MPSysExecScalar(cQuerySY1, "RECNO", {FwxFilial("SY1"), RetCodUsr(), " "})) > 0

        SY1->(DbGoTo(nRecnoSY1))

        For nLinha := 1 To Len(aCols)
            aCols[nLinha][nPosCompra] := SY1->Y1_COD
            
            If ExistTrigger("C7_COMPRA")
                RunTrigger(2, nLinha, Nil,, "C7_COMPRA")
            EndIf
            If ExistTrigger("C7_GRUPCOM")
                RunTrigger(2, nLinha, Nil,, "C7_GRUPCOM")
            EndIf
        Next nLinha
    EndIf 

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} _vIncoter
(Função para validar o incoter) - Melhoria 203 - Edson BelLa
@type  Static Function
@author Edson Bella - TOTVS
@since 11/11/2025
/*/
Static Function _vIncoter() As Logical

    Local lRet As Logical

    If (lRet := ExistCpo("DB6", cC7_INCOTER))
        If cC7_INCOTER == "CIF"
            cTpFrete := "C-CIF"
        Else   
            cTpFrete    := " "
            aValores[3] := 0
        EndIf
    End

Return lRet
