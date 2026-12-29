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

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZCOMF003 
Rdmake     responsavel pela inclusão/visualização/gravação de historicos da Solicitação de Compras
@class        Nao Informado
@from       Nao Informado
@param      _aParam - Com informações paramb do MT110TEL
@attrib        Nao Informado
@protected  Nao Informado
@author     DAC Denilso 
@version    Nao Informado
@since      20/08/2020  
@return        Logico
@sample     Nao Informado
@obs        Chamado pelo Ponto de Entrada MT110TEL
@project    CAOA
@menu       Nao Informado
@history    
--------------------------------------------------------------------------------------*/

User Function ZCOMF003(_aParam)

Local _lJob         := GetRemoteType() == -1 // Verifica se é job
Local _lZCONF003    := SuperGetMV( "CMV_COM001"  ,,.T.)
Local _lRet         := .T.
Private _nTamPar    := 0
Default _lPedido    := .F.
Default _aParam        := {}

    //Se for Job não chamar tela pois não existira os dados que são obrigatorios  para informações
    //_lZCONF003 parametro para ativar a utilização da funcionalidade deve ser cadastrado no configurador este parametro para ativar
    //DAC 18/02/2010

    If _lJob .or. !_lZCONF003  
        Return _lRet
    Endif     
    //Caso seja chamada do EIC não continuar
    If IsInCallStack("EICPO400")  .or. IsInCallStack("EICSI400") //C7_ORIGEM == EICPO400 SIGAEIC
        Return _lRet
    Endif
    ZCF003SCMN(_aParam)

Return _lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} ZCF003SCGR
Reestruturação montar tela de Histórico da Solicitação de Compras e chamada do PE MT110TEL
@author DAC denilso.carvalho
@since         20/08/2020
@param         _aParam - Com informações paramb do MT110TEL
@return        Logico
@project    CAOA
@menu       Nao Informado
@version     1.0
@obs        Chamado pelo Ponto de Entrada MT110TEL
@history    
/*/
//-------------------------------------------------------------------
Static Function ZCF003SCMN(_aParam)

	Local _oCourierNw    := TFont():New("Courier New",,,,.F.,,,,.F.,.F.)
	Local _cRestrito := GetNewPar("MV_CLRESTR" ,"ZRES")
	Local _lObrigSlt := GetNewPar("MV_COBRSLT" ,.F.)
	Local _oNewDialog   
	Local _aPosGet      
	Local _nOpcx        
	Local _nReg        
	Local _nSalta         
	Local _nCont          
	Local _nCol          
	Local _nLin
	Local _nPos
	Local _oMail
	Local _oMemo
	Local _bXTPIMPGWhen 
	//Local _oTpReq
	Local oEstEnt
	Local oMunEnt
	Local oMunDsc
	Local oNomRec
	Local oMailRe
	Local oCodFor
	Local oLojFor
	Local oNomFor
	Local oRecFon
	Local oPanelInf 

    If _aParam == Nil 
        Return .T.
    Endif

    If LEN(_aParam) < 4
        Return .T.
    Endif

     _oNewDialog   := _aParam[1]
    _aPosGet      := _aParam[2]
    _nOpcx        := _aParam[3]
    _nReg         := _aParam[4]
    _bXTPIMPGWhen := { || _nOpcx == 3 .Or. _nOpcx == 4 }   //_nOpcx == 2 .Or.

    // ** CAOA - COM - VARIAVEIS PARA DADOS COMPLEMENTARES - ROTINA ZCOMF003 - GAP COM007/001
    // **  VAIAVEIS PUBLICAS DEFINIDAS NO PROGRAMA ZCOMF003

    Public cC1_XTPIMP      := Space(06)
    Public cC1_NR_PRO      := Space(30)
	Public cC1_MOEDA  	:= 0 //Space(Len(SYF->YF_MOEFAT))
	Public cC1_MSKMOEDA := Space(Len(SYF->YF_MOEDA))
    Public cC1_XTPREQ    := Space(04)
    Public cC1_XREQUIS     := if( INCLUI,USRFULLNAME(),Space(30))
	Public cC1_CODFORN  := Space(6)
	Public cC1_LOJFORN  := Space(2)
	Public cC1_FORNECE  := Space(40)  
	
	Public cC1_XCODREQ  := Space(6)
	Public cC1_XMAILRE  := Space(60) //Space(300)
    Public cC1_XREQFON     := Space(15)
    Public cC1_XREQMAI     := if( INCLUI,UsrRetMail(RetCodUsr()),Space(50))
    Public cC1_XOBREQ     := Space(10)
    Public cC1_XOBITE   := Space(10)
	Public cC1_ENDENT   := Space(60) 
	Public cC1_COMPENT  := Space(25)
	Public cC1_BAIRENT  := Space(35)
	Public cC1_ESTENT   := Space(2)
	Public cC1_CEPENT   := Space(8)
	Public cC1_CODMUN   := Space(5)
	Public cC1_CIDENT   := SpacE(60)
	Public aC1_STRUCT   := {}
	
		If INCLUI
			cC1_XCODREQ := RetCodUsr()
			cC1_XREQUIS := UsrFullName(cC1_XCODREQ)
			cC1_XMAILRE := U_FGETMAIL(1)
			cC1_XREQFON := U_FGETMAIL(2)
		EndIf
	
	    //PARA EVITAR ERROS NA TELA NECESSARIO
	    If !INCLUI  //CASO NÃO SEJA INCLUSAO

		If ALTERA
			aC1_STRUCT   := ZGetEstr()
		EndIf
            If SC1->(FieldPos("C1_XTPIMP")) > 0
            cC1_XTPIMP  := SC1->C1_XTPIMP  
        Endif
        If SC1->(FieldPos("C1_NR_PRO")) > 0
            cC1_NR_PRO  := SC1->C1_NR_PRO  
        Endif
            If SC1->(FieldPos("C1_MOEDA")) > 0
              cC1_MOEDA  := SC1->C1_MOEDA  

			cAliasMOEDA := GetNextAlias()
			nCntMd := 0
		    cQMoeda := "SELECT DISTINCT YF_MOEDA "
			cQMoeda += "FROM " + RetSQLName("SYF")+" SYF "
			cQMoeda += "WHERE  SYF.D_E_L_E_T_ <> '*' AND YF_MOEFAT ="+Str(SC1->C1_MOEDA)+" AND "
			cQMoeda += "YF_FILIAL = '" + xFILIAL("SYF") +"' "

			DbUseArea( .T., "TOPCONN", TcGenQry(,,cQMoeda), cAliasMOEDA, .T., .F. )

			DbSelectArea((cAliasMOEDA))
			(cAliasMOEDA)->(dbGoTop())
			while (cAliasMOEDA)->(!Eof())
				nCntMd++

				If nCntMd == 1
					cC1_MSKMOEDA := (cAliasMOEDA)->YF_MOEDA
				Else
					cC1_MSKMOEDA := Space(Len(SYF->YF_MOEDA))
				EndIf

				(cAliasMOEDA)->(dbSkip())
			EndDo

			(cAliasMOEDA)->(dbCloseArea())
			
            Endif
            If SC1->(FieldPos("C1_XTPREQ")) > 0
              cC1_XTPREQ  := SC1->C1_XTPREQ  
            Endif
		If SC1->(FieldPos("C1_XSOL")) > 0
   	    	cC1_XCODREQ := SC1->C1_XSOL 
 	   	Endif
        If SC1->(FieldPos("C1_XREQUIS")) > 0
               cC1_XREQUIS := SC1->C1_XREQUIS 
            Endif
           If SC1->(FieldPos("C1_XREQFON")) > 0
            cC1_XREQFON := SC1->C1_XREQFON  
        EndIf
   		If SC1->(FieldPos("C1_XMAILRE")) > 0 //novo
     	   cC1_XMAILRE := SC1->C1_XMAILRE  
		EndIf
        If SC1->(FieldPos("C1_XREQMAI")) > 0
            cC1_XREQMAI := SC1->C1_XREQMAI  
        EndIf
        If SC1->(FieldPos("C1_XOBSREQ")) > 0
            cC1_XOBREQ := SC1->C1_XOBSREQ  
        Endif
        If SC1->(FieldPos("C1_XOBSITE")) > 0
            cC1_XOBITE := SC1->C1_XOBSITE  
        Endif
		If SC1->(FieldPos("C1_ENDENT")) > 0
			cC1_ENDENT := SC1->C1_ENDENT
		Endif
		If SC1->(FieldPos("C1_COMPENT")) > 0
			cC1_COMPENT := SC1->C1_COMPENT
		Endif
		If SC1->(FieldPos("C1_BAIRENT")) > 0
			cC1_BAIRENT := SC1->C1_BAIRENT
		Endif
		If SC1->(FieldPos("C1_ESTENT")) > 0
			cC1_ESTENT := SC1->C1_ESTENT
		Endif
		If SC1->(FieldPos("C1_CEPENT")) > 0
			cC1_CEPENT := SC1->C1_CEPENT
		Endif
		If SC1->(FieldPos("C1_CODMUN")) > 0
			cC1_CODMUN := SC1->C1_CODMUN
		Endif
		If SC1->(FieldPos("C1_CIDENT")) > 0
			cC1_CIDENT := SC1->C1_CIDENT
		Endif
		IF AllTrim(cC1_XTPREQ) $ _cRestrito 
			If SC1->(FieldPos("C1_FORNECE")) > 0
				cC1_CODFORN  := SC1->C1_FORNECE  
			Endif
			If SC1->(FieldPos("C1_LOJA")) > 0
				cC1_LOJFORN  := SC1->C1_LOJA 
			Endif
			If SC1->(FieldPos("C1_XTPREQ")) > 0
				cC1_FORNECE  := Posicione("SA2",1,xFilial("SA2")+cC1_CODFORN+cC1_LOJFORN,"A2_NOME")
			Endif
		EndIf
	Else
		cC1_MOEDA    := 1
		cC1_MSKMOEDA := "R$ "
		//cC1_XTPREQ  := "ZNOR"
		/*
		cC1_ENDENT  := Posicione("SM0",1,cEmpAnt+cFilEnt,"M0_ENDENT" )                                                                                                                                                   
		cC1_COMPENT := Posicione("SM0",1,cEmpAnt+cFilEnt,"M0_COMPENT")
		cC1_BAIRENT := Posicione("SM0",1,cEmpAnt+cFilEnt,"M0_BAIRENT")
		cC1_ESTENT  := Posicione("SM0",1,cEmpAnt+cFilEnt,"M0_ESTENT" )
		cC1_CEPENT  := Posicione("SM0",1,cEmpAnt+cFilEnt,"M0_CEPENT" )
		cC1_CODMUN  := Right(AllTrim(Posicione("SM0",1,cEmpAnt+cFilEnt,"M0_CODMUN")),5 ) 
		cC1_CIDENT  := Posicione("CC2",3,xFilial("CC2")+AllTrim(cC1_CODMUN),"CC2_MUN" )
		*/                                                                                                                                      
    Endif    

	_nCol  := Len(_aPosGet[1])+1  //pega o tamanho definido pelo padrão acrescentar a proxima
    _nCont := 1                     //Primeira coluna de impressão a linha

	For _nPos := 1 To 22
        //forço quebrar para a primeira linha neste ponto ex xreqemai
		If _nPos >= 21
            _nCont := 1
        EndIf
        aadd(_aPosGet[1],_aPosGet[1,_nCont])
        aadd(_aPosGet[1],_aPosGet[1,_nCont+1])
        _nCont += 2
    Next

    _nSalta := 15
    _nLin    := 63



	// Cria objeto Scroll
	oScroll := TScrollArea():New(_oNewDialog,_nLin,3.5,_aposget[1][2]*Iif(_nOpcx == 3,.93,.83),_aposget[2][6]*1.148) //
//	oScroll:Align := CONTROL_ALIGN_ALLCLIENT
	_nLin	:= 1
	
	// Cria painel
	@ _nLin,000 MSPANEL oPanelInf OF oScroll SIZE _aposget[1][4]-_aposget[1][2]-5,(_aposget[1][4]-_aposget[1][2]-5)*Iif(_nOpcx == 3,.73,.77) COLOR CLR_HRED  //aposget[2][6]*.3
	
	// Define objeto painel como filho do scroll
	oScroll:SetFrame( oPanelInf )

	@ _nLin, _aPosGet[1,1]-3.5 	SAY 'End.de Entrega' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGET cC1_ENDENT  PICTURE "@!" PIXEL SIZE 80,10 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Complemento' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5 MSGET cC1_COMPENT PICTURE "@!" PIXEL SIZE 120,10 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	@ _nLin, _aPosGet[1,5]-3.5 SAY 'Bairro' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,6]-3.5 MSGET cC1_BAIRENT PICTURE "@!" PIXEL SIZE 70,10 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	_nLin += _nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'U.F.' PIXEL SIZE 30,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGET oEstEnt VAr cC1_ESTENT  PICTURE "@!" PIXEL SIZE 30,10 Valid (Vazio() .or. Iif(ExistCpo("SX5","12"+cC1_ESTENT),(cC1_CODMUN:=Space(5),oMunEnt:Refresh(),cC1_CIDENT:=Space(60),oMunDsc:Refresh(),.T.),.F.)) F3 "12" WHEN _nOpcx == 3 Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Municipio' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5  MSGET oMunEnt Var cC1_CODMUN PICTURE "@!" PIXEL SIZE 30,10 F3 "CC2_C1" WHEN !Empty(cC1_ESTENT) .And. Eval( _bXTPIMPGWhen ) VAlid(VAzio() .Or. Iif(ExistCpo("CC2",cC1_ESTENT+cC1_CODMUN,1),(cC1_CIDENT:=CC2->CC2_MUN,oMunDsc:Refresh(),.T.),.F.) .And.Eval( _bXTPIMPGWhen ) ) Of oPanelInf
	@ _nLin, _aPosGet[1,4]+33.5 MSGET oMunDsc Var cC1_CIDENT PICTURE "@!" PIXEL SIZE 60,10 WHEN .F. Of oPanelInf

	@ _nLin, _aPosGet[1,5]-3.5 SAY 'CEP' PIXEL SIZE 60,10 Of oPanelInf
	@ _nLin, _aPosGet[1,6]-3.5 MSGET cC1_CEPENT PICTURE "@!" PIXEL SIZE 60,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf




	_nLin += _nSalta
/*
	SX3->(DbSetOrder(2))
	SX3->(DbSeek("C1_XTPREQ"))
	_aTpReq := StrTokArr(AllTrim(SX3->X3_CBOX),";")



	If _nOpcx == 3  //SE FOR INCLUSÃO
		cC1_XTPREQ 	:= SubsTr(_aTpReq [1],1,at("=",_aTpReq [1])-1) 
	EndIf
*/
	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Tp Req' PIXEL SIZE 50,10 Of oPanelInf
//	@ _nLin, _aPosGet[1,_nCol+=1]-5 MSCOMBOBOX _oTpReq VAR cC1_XTPREQ ITEMS _aTpReq Valid !Empty(cC1_XTPREQ) PIXEL SIZE 70, 013 Of oPanelInf COLORS 0, 16777215 PIXEL
	@ _nLin, _aPosGet[1,2]-3.5 MSGET cC1_XTPREQ  PICTURE "@!" PIXEL SIZE 30,10 Valid (Iif( !(cC1_XTPREQ$_cRestrito),(cC1_CODFORN:=Space(6),cC1_LOJFORN:=Space(2),cC1_FORNECE:=Space(40),oCodFor:Refresh(),oLojFor:Refresh(),oNomFor:Refresh()),.T.),!Vazio() .AND. ExistCpo("Z06")) F3 "Z06SC" WHEN _nOpcx == 3  Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5  SAY 'Codigo/Loja Fornec.' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5  MSGET oCodFor Var cC1_CODFORN PICTURE "@!" Valid (cC1_FORNECE:=Posicione("SA2",1,xFilial("SA2")+cC1_CODFORN,"A2_NOME"),oNomFor:Refresh(),Empty(cC1_CODFORN).Or.ExistCpo("SA2",cC1_CODFORN,1)) F3 "SA2" PIXEL SIZE 40,10   WHEN Eval( _bXTPIMPGWhen ).And. AllTrim(cC1_XTPREQ) $ _cRestrito Of oPanelInf
	@ _nLin, _aPosGet[1,4]+35 MSGET oLojFor Var cC1_LOJFORN PICTURE "@!" Valid (cC1_FORNECE:=Posicione("SA2",1,xFilial("SA2")+cC1_CODFORN+cC1_LOJFORN,"A2_NOME"),oNomFor:Refresh(),Empty(cC1_LOJFORN).Or.ExistCpo("SA2",cC1_CODFORN+cC1_LOJFORN,1)) PIXEL SIZE 30,10   WHEN Eval( _bXTPIMPGWhen ).And. AllTrim(cC1_XTPREQ) $ _cRestrito Of oPanelInf

	@ _nLin, _aPosGet[1,5]-3.5 SAY 'Razão Social' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,6]-3.5 MSGET oNomFor Var cC1_FORNECE PICTURE "@!" PIXEL SIZE 150,10 WHEN .F. Of oPanelInf


	_nLin += _nSalta


	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Cod. Req./Receb.' PIXEL SIZE 90,10 Of oPanelInf
	//@ _nLin, _aPosGet[1,_nCol+=1]-5 MSGET cC1_XCODREQ PICTURE "@!" Valid (cC1_XREQUIS:=UsrFullName(cC1_XCODREQ),oNomRec:Refresh(),cC1_XMAILRE:=U_FGETMAIL(1),oMailRe:Refresh(),cC1_XREQFON:=U_FGETMAIL(2),oRecFon:Refresh(),Empty(cC1_XCODREQ).Or.ExistCpo("SAI",cC1_XCODREQ,2)) F3 "SAI" PIXEL SIZE 60,10   WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGET cC1_XCODREQ PICTURE "@!"  Valid (Iif(VldCodRq(),(oNomRec:Refresh(),oMailRe:Refresh(),oRecFon:Refresh(),.T.),.F.)) PIXEL SIZE 60,10 WHEN Eval( _bXTPIMPGWhen ) F3 Iif(_lObrigSlt,"SAI","USR") Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Nome Requis./Recebedor' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5 MSGET oNomRec Var cC1_XREQUIS PICTURE "@!" Valid !Empty(cC1_XREQUIS) PIXEL SIZE 90,10   WHEN Eval( _bXTPIMPGWhen ).And.Empty(cC1_XCODREQ) Of oPanelInf

//	@ _nLin, _aPosGet[1,5]-3.5 SAY 'E-Mail Req./Receb.' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,5]-3.5 SAY 'E-Mail/Tel. Req./Receb.' PIXEL SIZE 90,10 Of oPanelInf
	@ _nLin, _aPosGet[1,6]-3.5 MSGET oMailRe VAr cC1_XMAILRE PICTURE "@!" Valid (Empty(cC1_XMAILRE) .or. IsEmail(cC1_XMAILRE)) PIXEL SIZE 80,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf
	@ _nLin, _aPosGet[1,6]+78.5 MSGET oRecFon Var cC1_XREQFON PICTURE "@R (99) 99999-9999" Valid !Empty(cC1_XREQFON) .and. Len(AllTrim(cC1_XREQFON)) >= 10 PIXEL SIZE 60,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

//	_nLin += _nSalta
//	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Tel. Req./Receb.' PIXEL SIZE 90,10 Of oPanelInf
//	@ _nLin, _aPosGet[1,2]-3.5 MSGET oRecFon Var cC1_XREQFON PICTURE "@R (99) 99999-9999" Valid !Empty(cC1_XREQFON) .and. Len(AllTrim(cC1_XREQFON)) >= 10 PIXEL SIZE 60,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	_nLin += _nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Tp Import' PIXEL SIZE 30,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 MSGET cC1_XTPIMP  PICTURE "@!" PIXEL SIZE 30,10 Valid (Vazio() .or. ExistCpo("ZZ8")) F3 "ZZ8" WHEN _nOpcx == 3 Of oPanelInf

	@ _nLin, _aPosGet[1,3]-3.5 SAY 'Proforma' PIXEL SIZE 30,10 Of oPanelInf
	@ _nLin, _aPosGet[1,4]-3.5 MSGET cC1_NR_PRO PICTURE "@!" PIXEL SIZE 30,10  WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	@ _nLin, _aPosGet[1,5]-3.5 SAY 'Moeda' PIXEL SIZE 30,10 Of oPanelInf
	@ _nLin, _aPosGet[1,6]-3.5 MSGET cC1_MSKMOEDA PICTURE "@!" PIXEL SIZE 30,10 F3 "ZSYF"  WHEN Eval( _bXTPIMPGWhen ) VAlid( Iif(ExistCpo("SYF"),(cC1_MOEDA:=Posicione("SYF",1,xFilial("SYF")+cC1_MSKMOEDA,"YF_MOEFAT"),.T.),.F.)) Of oPanelInf
	@ _nLin, _aPosGet[1,6]+25 MSGET cC1_MOEDA PICTURE "@!" PIXEL SIZE 30,10 WHEN .F. Of oPanelInf

	_nLin += _nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'E-Mail' PIXEL SIZE 30,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get _oMail VAR cC1_XREQMAI MEMO SIZE 640, 26.5 Valid !Empty(cC1_XREQMAI) /*.and. IsEmail(cC1_XREQMAI)*/      WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf PIXEL FONT _oCourierNw 
//	@ _nLin, _aPosGet[1,_nCol+=1] MSGET cC1_XREQMAI   Valid !Empty(cC1_XREQMAI) /*.and. IsEmail(cC1_XREQMAI)*/ PIXEL SIZE 540,10 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf

	_nLin += _nSalta+_nSalta

	@ _nLin, _aPosGet[1,1]-3.5 SAY 'Obs. Geral S.C.' PIXEL SIZE 40,10 Of oPanelInf
	@ _nLin, _aPosGet[1,2]-3.5 Get _oMemo VAR cC1_XOBREQ  MEMO SIZE 640, 30 Valid !Empty(cC1_XOBREQ) .and. Len(AllTrim(cC1_XOBREQ)) >= 06 WHEN Eval( _bXTPIMPGWhen ) Of oPanelInf PIXEL FONT _oCourierNw 

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} ZCF003SCVD
Validação das informações do historico da Solicitação de Compras
@author DAC denilso.carvalho
@since         20/08/2020
@param         Nao Informado
@return        Logico
@project    CAOA
@menu       Nao Informado
@version     1.0
@obs        Chamado pelo Ponto de Entrada MT110TOK
@history    
/*/
//-------------------------------------------------------------------

User Function ZCF003SCVD()

Local _lRet := .T.
Local _aMsg := {}
Local _cMsg
Local _nPos
Local nI      := 1
Local aEmails := {}
Local _cRestrito := GEtNewPar("MV_CLRESTR","ZRES")
Local _lObrigSlt := GetNewPar("MV_COBRSLT" ,.F.)


If !IsBlind()
        If Type("cC1_XTPREQ") == "C" .and. Empty(cC1_XTPREQ)
            Aadd(_aMsg,"Tipo de requisicao não informada !")
        Endif

		IF AllTrim(cC1_XTPREQ) $ _cRestrito .And. (Empty(cC1_CODFORN) .Or. Empty(cC1_LOJFORN))
			Aadd(_aMsg,"Fornecedor e/ou Loja não informado(s) !")
		EndIf
        If Type("cC1_XREQUIS") == "C" .and. Empty(cC1_XREQUIS)
            Aadd(_aMsg,"Nome do requisitante não informado !")
        Endif

        If Type("cC1_XREQFON") == "C" 
            If Empty(cC1_XREQFON)
                Aadd(_aMsg,"Telefone do requisitante não informado !")
            Else
                If Len(AllTrim(cC1_XREQFON)) < 10                                                            
                    Aadd(_aMsg,"Telefone do requisitante não esta correto, verificar informações como o DDD !")
                Endif
            EndIf
        Endif

        If Type("cC1_XREQMAI") == "C" 
            If Empty(cC1_XREQMAI)
                Aadd(_aMsg,"Email do requisitante não informado !")
            Else
                aEmails := StrTokArr(cC1_XREQMAI, ";")
                For nI := 1 To Len(aEmails)
                    If !IsEmail(aEmails[nI])                                                                   
                        Aadd(_aMsg,"Email do requisitante não esta correto !")
                    EndIf
                Next nI
            Endif
        Endif

		If _lObrigSlt .And. Type("cC1_XCODREQ") == "C" 
			If Empty(cC1_XCODREQ)
				Aadd(_aMsg,"Código do requisitante não informado !")
			EndIf 
		EndIf

EndIf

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

//-------------------------------------------------------------------
/*/{Protheus.doc} ZCF003SCGR
Gravar dados de campos customizados da Solicitação de Compras
@author DAC denilso.carvalho
@since         20/08/2020
@param         _lCopia - Indica se é uma copia
@return        Logico
@project    CAOA
@menu       Nao Informado
@version     1.0
@obs        Chamado pelo Ponto de Entrada MT110GRV
@history    
/*/
//-------------------------------------------------------------------
User Function ZCF3SCGR(_lCopia)

	Local _cRestrito := GEtNewPar("MV_CLRESTR","ZRES")
	Local _cMotP17   := ""

	//SLA
	Local nSlaDco   := 0
	Local nSlaDut   := 0
	Local dSlaDco   := cTod("//")
	Local dSlaDut   := cTod("//")

	Default _lCopia := .F.

	//Sem interface com o usuário -
	If IsBlind() // .or. _lCopia - ID 137 - Retirada validação que não copiava os campos customizados
        Return Nil
    Endif

    RecLock("SC1",.F.)
    If Type("cC1_XTPIMP") == "C"     .and. !Empty(cC1_XTPIMP)     .and. SC1->(FieldPos("C1_XTPIMP")) > 0
        SC1->C1_XTPIMP := UPPER(cC1_XTPIMP)
    Endif

    If Type("cC1_NR_PRO") == "C"     .and. !Empty(cC1_NR_PRO)     .and. SC1->(FieldPos("C1_NR_PRO")) > 0
        SC1->C1_NR_PRO := UPPER(cC1_NR_PRO)
    Endif

	/*
    If Type("cC1_MOEDA") == "C"      .and. !Empty(cC1_MOEDA)     .and. SC1->(FieldPos("C1_MOEDA")) > 0
        IF UPPER(cC1_MOEDA) = '001' .OR. ALLTRIM(UPPER(cC1_MOEDA)) = "01"  .OR. ALLTRIM(UPPER(cC1_MOEDA)) = "1"     //era SC1->C1_MOEDA := UPPER(cC1_MOEDA)
            SC1->C1_MOEDA := 1
        ELSEIF UPPER(cC1_MOEDA) = '002' .OR. ALLTRIM(UPPER(cC1_MOEDA)) ="02" .OR. ALLTRIM(UPPER(cC1_MOEDA)) ="2"
            SC1->C1_MOEDA := 2
        ENDIF
    Endif
	*/
	If Type("cC1_MOEDA") == "N"  	.and. !Empty(cC1_MOEDA) 	.and. SC1->(FieldPos("C1_MOEDA")) > 0
		SC1->C1_MOEDA := cC1_MOEDA
	EndIf

    If Type("cC1_XTPREQ") == "C"     .and. !Empty(cC1_XTPREQ)     .and. SC1->(FieldPos("C1_XTPREQ")) > 0
        SC1->C1_XTPREQ := UPPER(cC1_XTPREQ)
    Endif

    If Type("cC1_XREQUIS") == "C"     .and. !Empty(cC1_XREQUIS)     .and. SC1->(FieldPos("C1_XREQUIS")) > 0
        SC1->C1_XREQUIS := UPPER(cC1_XREQUIS)
    Endif

    If Type("cC1_XREQFON") == "C"     .and. !Empty(cC1_XREQFON)     .and. SC1->(FieldPos("C1_XREQFON")) > 0
        SC1->C1_XREQFON := UPPER(cC1_XREQFON)
    EndIf

    If Type("cC1_XREQMAI") == "C"     .and. !Empty(cC1_XREQMAI)     .and. SC1->(FieldPos("C1_XREQMAI")) > 0
        SC1->C1_XREQMAI := UPPER(cC1_XREQMAI)
    EndIf

    If Type("cC1_XOBREQ") == "C"     .and. !Empty(cC1_XOBREQ)     .and. SC1->(FieldPos("C1_XOBSREQ")) > 0
        SC1->C1_XOBSREQ := Upper(cC1_XOBREQ)
    EndIf

	//    If Type("cC1_XOBITE") == "C" 	.and. !Empty(cC1_XOBITE) 	.and. SC1->(FieldPos("C1_XOBSITE")) > 0
	//        SC1->C1_XOBSITE := Upper(cC1_XOBITE)
	//	EndIf
	If AllTrim(cC1_XTPREQ) $ _cRestrito
		If Type("cC1_CODFORN") == "C" 	.and. !Empty(cC1_CODFORN) 	.and. SC1->(FieldPos("C1_FORNECE")) > 0
			SC1->C1_FORNECE := cC1_CODFORN
		EndIf
		If Type("cC1_LOJFORN") == "C" 	.and. !Empty(cC1_LOJFORN) 	.and. SC1->(FieldPos("C1_LOJA")) > 0
			SC1->C1_LOJA := cC1_LOJFORN
		EndIf
	EndIf    
	If Type("cC1_XCODREQ") == "C" 	.and. !Empty(cC1_XCODREQ) 	.and. SC1->(FieldPos("C1_XSOL")) > 0
        SC1->C1_XSOL := cC1_XCODREQ
	EndIf
    If Type("cC1_XMAILRE") == "C" 	.and. !Empty(cC1_XMAILRE) 	.and. SC1->(FieldPos("C1_XMAILRE")) > 0
        SC1->C1_XMAILRE := cC1_XMAILRE
	EndIf
	If !Empty(cC1_ENDENT) .Or. !Empty(cC1_COMPENT) .Or. !Empty(cC1_BAIRENT) .Or. !Empty(cC1_ESTENT) .Or.!Empty(cC1_CODMUN) .Or.!Empty(cC1_CIDENT)
		If Type("cC1_ENDENT") == "C"  	.and. SC1->(FieldPos("C1_ENDENT")) > 0
			SC1->C1_ENDENT := cC1_ENDENT 
		Endif
		If Type("cC1_COMPENT") == "C" 	.and. SC1->(FieldPos("C1_COMPENT")) > 0
			SC1->C1_COMPENT := cC1_COMPENT
		Endif
		If Type("cC1_BAIRENT") == "C" 	.and. SC1->(FieldPos("C1_BAIRENT")) > 0
			SC1->C1_BAIRENT := cC1_BAIRENT
		Endif
		If Type("cC1_ESTENT") == "C" 	.and. SC1->(FieldPos("C1_ESTENT")) > 0
			SC1->C1_ESTENT := cC1_ESTENT
		Endif
		If Type("cC1_CEPENT") == "C" 	.and. SC1->(FieldPos("C1_CEPENT")) > 0
			SC1->C1_CEPENT := cC1_CEPENT
		Endif
		If Type("cC1_CODMUN") == "C" 	.and. SC1->(FieldPos("C1_CODMUN")) > 0
			SC1->C1_CODMUN := cC1_CODMUN
		Endif
		If Type("cC1_CIDENT") == "C" 	.and. SC1->(FieldPos("C1_CIDENT")) > 0
			SC1->C1_CIDENT := cC1_CIDENT
		Endif
	EndIf

	//SLA
	If SC1->C1_APROV <> "B"

		//SLA
		Z06->(DbSetOrder(1))
		If Z06->(DbSeek(xFilial("Z06")+UPPER(cC1_XTPREQ)))
			nSlaDco := Z06->Z06_DCORRI
			nSlaDut := Z06->Z06_DUTEIS
		EndIf
		dSlaDco := dDatabase+nSlaDco
		dSlaDut := U_C_SomaDU(dDatabase,nSlaDut,SC1->C1_XCODCOM)

		If SC1->(FieldPos("C1_XCODREQ")) > 0
			SC1->C1_XCODREQ := UPPER(cC1_XTPREQ)
		Endif
		If SC1->(FieldPos("C1_XSLADCO")) > 0
			SC1->C1_XSLADCO := dSlaDco
		Endif
		If SC1->(FieldPos("C1_XSLADUT")) > 0
			SC1->C1_XSLADUT := dSlaDut
		Endif
		If SC1->(FieldPos("C1_XDTLIBE")) > 0
			SC1->C1_XDTLIBE := dDatabase
		Endif
		If SC1->(FieldPos("C1_XHRAPR")) > 0
			SC1->C1_XHRAPR := Time()
		Endif
		//If SC1->(FieldPos("C1_XUSRLIB")) > 0
		//	SC1->C1_XUSRLIB := UsrRetName(RetCodUsr())
		//Endif
		//Filial, SC, Item, Produto, Data, Hora, Status, Motivo, Observ(memo)
		//U_GRVMOVSC(SC1->C1_FILIAL,SC1->C1_NUM,SC1->C1_ITEM,SC1->C1_PRODUTO,"SC Incluida","","")
	Else
        If SC1->(FieldPos("C1_XCODREQ")) > 0
        	SC1->C1_XCODREQ := ""
        Endif
        If SC1->(FieldPos("C1_XSLADCO")) > 0
            SC1->C1_XSLADCO := CTOD("  /  /  ")
    	Endif
        If SC1->(FieldPos("C1_XSLADUT")) > 0
        	SC1->C1_XSLADUT := CTOD("  /  /  ")
        Endif
        If SC1->(FieldPos("C1_XDTLIBE")) > 0
            SC1->C1_XDTLIBE := CTOD("  /  /  ")
    	Endif
        If SC1->(FieldPos("C1_XHRAPR")) > 0
            SC1->C1_XHRAPR := ""
        Endif
        If SC1->(FieldPos("C1_XUSRLIB")) > 0
            SC1->C1_XUSRLIB := ""
        Endif
    EndIf
    SC1->(MsUnLock())

	If INCLUI .Or. _lCopia
		_cMotP17 := "SC Incluida"
	ELSEIF ALTERA
		_cMotP17 := "SC Alterada"
	ELSE
		_cMotP17 := "SC Excluida"
	EndIf
	//Filial, SC, Item, Produto, Data, Hora, Status, Motivo, Observ(memo)
	U_GRVMOVSC(SC1->C1_FILIAL,SC1->C1_NUM,SC1->C1_ITEM,SC1->C1_PRODUTO,_cMotP17,"",SC1->C1_XOBSREQ+chr(13)+chr(10)+"Obs.Item:"+SC1->C1_XOBSITE)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} ZCF003PCSC
Gravar dados da Solicitação de Compras o Pedido de Compras
@author DAC denilso.carvalho
@since         20/08/2020
@param         _lCopia - Indica se é uma copia
@return        Logico
@project    CAOA
@menu       Nao Informado
@version     1.0
@obs        Chamado pelo Ponto de Entrada MT120FIM
@history    
/*/
//-------------------------------------------------------------------
//DAC 04/09/2020
//Avaliar se retira este campo e C7_XOBSCOT (o mesmo também ja possui nome errado de cotação não de SV)
//esta funcionalidade se o acesso deverá ser direto na Socilitação de Compras
Static Function ZCF003PCSC()

Local _cNumSC     := SC7->C7_NUMSC
Local _cObs       := ""
Local _lRet     := .T.

    If IsBlind() .or. Empty(_cNumSC) //interface com o usuário
        Return _lRet
    Endif

    BeginSql Alias _cAliasTab    
           SELECT SC1.C1_XOBSREQ
        FROM %Table:SC1%  SC1 
        WHERE     SC1.C1_FILIAL     = %xFilial:SC1% 
            AND SC1.C1_NUM         = %Exp:_cNumSC%
            AND SC1.C1_XOBSREQ <> ' '
            AND SC1.%notDel%
        GROUP BY SC1.C1_XOBSREQ     
    EndSQL
    If (_cAliasTab)->(EOF()) ; Return _lRet ;     Endif

    While (_cAliasTab)->(!EOF())
        _cObs += (AllTrim((_cAliasTab)->C1_XOBSREQ) +" ")
        (_cAliasTab)->(DbSkip())
    Enddo

    If Empty(_cObs)    
        Return _lRet
    Endif

    RecLock("SC7",.F.)
    SC7->C7_XOBSCOT := _cObs
    SC7->(MsUnlock())

Return _lRet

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
User FUNCTION FVALTPO( cP_ACAO, xVar, xVar2, nOperacao As Numeric, lCopia As Logical)
    Local lRet
    Local cQuery := ""
    Local aSetField   := {}

	Default lCopia := .F.

    lRet    := .T.
    cP_ACAO := IF(cP_ACAO==NIL,"",UPPER(cP_ACAO))
    IF cP_ACAO == "SC"
        ZA4->( dbSetOrder(3) )
        If !( ZA4->( dbSeek( FWxFilial("ZA4") + "SC" + xVar    )    )   )
            MSGINFO("Não existe Amarração para esse Tipo de Documento X Solicitação de Compras !","Atenção!")
            lRet := .F.
        Endif
    ELSEIF cP_ACAO == "CP"
        ZA4->( dbSetOrder(3) )
        IF !FWIsInCallStack("MATA110")
            cQuery := "SELECT C1_FILIAL, C1_NUM , C1_XTPREQ"
            cQuery += " FROM " + RetSQLName("SC1")
            // Trecho descontinuado BSO MigCli
            /*
            cQuery += " WHERE  D_E_L_E_T_ <> '*' AND C1_XNUMCTP ='" + SC3->C3_NUM + "'"
            */
            cQuery += " WHERE  D_E_L_E_T_ = ' ' AND C1_XNUMCTP ='" + SC3->C3_NUM + "'"
            cQuery += " AND C1_FILIAL = '" + xFILIAL("SC3") +"' "
            cQuery += " GROUP BY C1_FILIAL, C1_NUM , C1_XTPREQ "

            cQuery := ChangeQuery( cQuery )

            MPSysOpenQuery( cQuery, "TRB", aSetField )
            If  TRB->( Eof() )
                If !( ZA4->( dbSeek( FWxFilial("ZA4") + "CP" + xVar    )    )   )
                    MSGINFO("Não existe Amarração para esse Tipo de Documento X Contrato de Parceira !","Atenção!")
                    lRet := .F.
                Endif
            ELSE
                   If !( ZA4->( dbSeek( FWxFilial("ZA4") + "SC" + TRB->C1_XTPREQ + "CP" + xVar    )    )   )
                    MSGINFO("Não existe Amarração para esse Tipo de Documento X Contrato de Parceira !","Atenção!")
                    lRet := .F.
                Endif
            ENDIF
            TRB->( DbCloseArea() )
        ELSE
            If !( ZA4->( dbSeek( FWxFilial("ZA4") + "SC" + xVar2  + "CP" + xVar   )    )   )
                MSGINFO("Não existe Amarração para essa Solicitação de Compras X Pedido de Compras!","Atenção!")
                lRet := .F.
            Endif
        ENDIF
    ELSEIF cP_ACAO == "PC"
		//Somente valida se for alteração ou inclusão
		If (nOperacao == 3 .Or. lCopia) .Or. nOperacao == 4//(Inclui .Or. Altera)
	        ZA4->( dbSetOrder(3) )
	        IF EMPTY(cC7_XTPRE2) 
	            If !( ZA4->( dbSeek( FWxFilial("ZA4") + "PC" + xVar    )    )   )
	                MSGINFO("Não existe Amarração para esse Tipo de Documento X Pedido de Compras!","Atenção!")
	                lRet := .F.
	            Endif
	        else
	            If !( ZA4->( dbSeek( FWxFilial("ZA4") + "SC" + cC7_XTPRE2  + "PC" + xVar   )    )   )
	                MSGINFO("Não existe Amarração para essa Solicitação de Compras X Pedido de Compras!","Atenção!")
	                lRet := .F.
	            Endif
	        Endif
		EndIf
    ELSEIF cP_ACAO == "AE"
        ZA4->( dbSetOrder(3) )
        If !( ZA4->( dbSeek( FWxFilial("ZA4") + "AE" + xVar    )    )   )
            MSGINFO("Não existe Amarração para esse Tipo de Documento X Autorização de Entrega!","Atenção!")
            lRet := .F.
        Endif
    ENDIF
RETURN(lRet)

/*
=====================================================================================
Programa.:              FGETMAIL		
Autor....:              CAOA - Sandro Ferreira 
Data.....:              16/05/2022
Descricao / Objetivo:   Funcao para validação dos tipos de documentos
Doc. Origem:           
Solicitante:            Julia
Uso......:              CAOA Montadora.
Obs......:              Função para validar os campos digitados
=====================================================================================
*/
User FUNCTION FGETMAIL(nTipoDd) //1-email; 2-telefone

Local cRet := ""

SAI->(dbSetORder(2))
SAI->(dbSeek(xFilial("SAI")+cC1_XCODREQ))
While SAI->(!Eof()) .And. SAI->(AI_FILIAL+AI_USER)==xFIlial("SAI")+cC1_XCODREQ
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
		cRet := UsrRetMail(cC1_XCODREQ)
		If Empty(cRet)
			cRet := Space(60)
		EndIf
	Else
		cRet := Space(15)
	EndIf
EndIf

Return(cRet)

/*
=====================================================================================
Programa.:              GrvMovSC		
Autor....:              CAOA - Sandro Ferreira 
Data.....:              16/05/2022
Descricao / Objetivo:   Funcao para validação dos tipos de documentos
Doc. Origem:           
Solicitante:            Julia
Uso......:              CAOA Montadora.
Obs......:              Função para validar os campos digitados
=====================================================================================
*/
User FUNCTION GrvMovSC(cFilSC,cNumSc,cItemSc,cProdSc,cStatus,cMotivo,mObs,cUser) //Filial, SC, Item, Produto, Status, Motivo, Observ(memo)

	Local aArea		As Array
	Local cUserGrv	As Character

	Default _cUser := ""

	aArea		:= GetArea() 
	cUserGrv	:= IIf(FwIsInCallStack("U_ZCOMF015"), cUser, RetCodUsr())

	DbSelectArea("P17")

	RecLock("P17", .T.)
	P17->P17_FILIAL	:= cFilSC
	P17->P17_NUM	:= cNumSc
	P17->P17_ITEM	:= cItemSc
	P17->P17_PRODUT	:= cProdSc
	P17->P17_DATA	:= dDataBase
	P17->P17_HORA	:= Time()
	P17->P17_STATUS	:= cStatus
	P17->P17_MOTIVO	:= cMotivo
	P17->P17_OBS	:= mObs
	P17->P17_USER	:= cUserGrv
	P17->P17_NOMUSR	:= AllTrim(Upper(UsrRetName(cUserGrv)))
	P17->(MsUnLock())

	RestArea(aArea)

Return Nil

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
	If ExistCpo("SAI",cC1_XCODREQ,2)
		lRet := .T.
		cC1_XREQUIS := UsrFullName(cC1_XCODREQ)
		cC1_XMAILRE := U_FGETMAIL(1)
		cC1_XREQFON := U_FGETMAIL(2)
	EndIf
Else
	If Empty(cC1_XCODREQ)
		lRet := .T.
		cC1_XREQUIS := Space(30)
		cC1_XMAILRE := Space(60)
		cC1_XREQFON := Space(15)		
	Else
		If UsrExist(cC1_XCODREQ)
			lRet := .T.
			cC1_XREQUIS := UsrFullName(cC1_XCODREQ)
			cC1_XMAILRE := U_FGETMAIL(1)
			cC1_XREQFON := U_FGETMAIL(2)
		Endif
	EndIf
EndIf

Return(lRet)

/*/{Protheus.doc} SomDiaUt
Desconsidera sábados/domingos e feriados conforme cadastro da tabela 63 no SX5
@author Victor Ramon - DV2
@since 02/08/2024
@version 1.0
    @return Nil, Função não tem retorno
    @example
    @obs 
/*/
USer function C_SomaDU(dData,nDias,cComprad)

Local nCont := 0

While nCont < nDias
	dData += 1
	nCont +=  Iif( dData==U_DtVldCal(dData,cComprad),1,0) 
EndDo

Return dData

Static Function ZGetEstr()

Local aAreaSC1 := SC1->(GetArea())
Local aAreaSX3 := SX3->(GetArea())
Local cFilSC1  := SC1->C1_FILIAL
Local cNumSC1  := SC1->C1_NUM
Local cQry     := ""
Local cCodDBM  := ""
Local cIteDBM  := ""
Local cAlQry   := GetNextAlias()
Local aCampos  := {}
Local aClone   := {}
Local aAprov   := {}
Local cCampos  := ""
Local aRet     := {}
Local nx       := 0

SX3->(dbSetOrder(2))
DBM->(dbSetOrder(2))

ZJE->(dbSetOrder(1))
ZJE->(dbSeek(xFilial("ZJE")+"SC"))
While ZJE->(!Eof()) .And. ZJE->(ZJE_FILIAL+ZJE_TIPO) == xFilial("ZJE")+"SC"
	If SX3->(dbSeek(ZJE->ZJE_CAMPO))
		aAdd(aCampos,{AllTrim(ZJE->ZJE_CAMPO),ZJE->ZJE_REGRA,nil})
		cCampos += ZJE->ZJE_CAMPO+','
	EndIf
	ZJE->(dbSkip())
EndDo

cQry := "SELECT C1_ITEM AS ITEM, "+cCampos+" SC1.R_E_C_N_O_ AS RECNO "
cQry += "FROM "+RetSqlName("SC1")+" SC1 " 
cQry += "WHERE "
cQry += "SC1.C1_FILIAL = '"+cFilSC1+"' AND " 
cQry += "SC1.C1_NUM    = '"+cNumSC1+"' AND "
cQry += "SC1.D_E_L_E_T_ <> '*' "

DbUseArea( .T., "TOPCONN", TcGenQry(,,cQry), cAlQry, .T., .F. )
DbSelectArea((cAlQry))
(cAlQry)->(dbGoTop())

While (cAlQry)->(!Eof())

	aAprov := {}
	cCodDBM  := Left(cNumSC1+Space(TAMSX3("DBM_NUM")[1]),TAMSX3("DBM_NUM")[1])
	cIteDBM  := Left((cAlQry)->ITEM+Space(TAMSX3("DBM_ITEM")[1]),TAMSX3("DBM_ITEM")[1])

	DBM->(dbSeek(xFilial("DBM")+"SC"+cCodDBM+cIteDBM))
	While DBM->(!Eof()) .And. DBM->(DBM_FILIAL+DBM_TIPO+DBM_NUM+DBM_ITEM) == xFilial("DBM")+"SC"+cCodDBM+cIteDBM
		aAdd(aAprov,{   DBM->DBM_FILIAL ,;
						DBM->DBM_TIPO   ,;
						DBM->DBM_NUM    ,;
						DBM->DBM_ITEM   ,;
						DBM->DBM_ITEMRA ,;
						DBM->DBM_GRUPO  ,;
						DBM->DBM_ITGRP  ,;
						DBM->DBM_USER   ,;
						DBM->DBM_APROV  ,;
						DBM->DBM_USAPRO ,;
						DBM->DBM_VALOR  ,;
						DBM->DBM_XSTATUS})
		DBM->(dbSkip())
	EndDo

	aClone := aCampos
	For nx := 1 To Len(aClone)
		aClone[nx,3] := &(aClone[nx,1])
	Next
	aAdd(aRet,{cFilSC1,cNumSC1,(cAlQry)->ITEM,aClone,aAprov})	
	(cAlQry)->(dbSkip())
Enddo
(cAlQry)->(dbCloseArea())

RestArea(aAreaSC1)
RestArea(aAreaSX3)

Return(aRet)

/*/{Protheus.doc} ZCF03SC1
Executa a função ZCF3SCGR para atualização dos campos customizados.

@project	ID 5733
@type       Static Function
@author     Rafael Riego
@since      12/02/2026
@param		cNumPedido, character, número do pedido
@param		lCopia, logical, se é uma cópia
/*/
User Function ZCF03SC1(cNumPedido As Character, lCopia As Logical)

	Local aArea		As Array
	Local cChave	As Character

	aArea 	:= {SC1->(GetArea()), GetArea()}
	cChave	:= FwXFilial("SC1") + cNumPedido

	SC1->(DbSetOrder(1))
	If SC1->(DbSeek(cChave))
		While SC1->(!(EoF())) .And. SC1->(C1_FILIAL + C1_NUM) == cChave
			U_ZCF3SCGR(lCopia)
			SC1->(DbSkip())
		End
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})

Return Nil
