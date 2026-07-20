#INCLUDE "PROTHEUS.CH"
#INCLUDE 'RWMAKE.CH'
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "TOTVS.ch"
/*/
{Protheus.doc} ZEICF035
@param
@author Antonio Oliveira
@version P12.1.23
@since 25/05/2026
@return NIL
@obs e chamdo pelo PE IDI154MNU_PE cria opcaos: Importa Itens
@project
@history Importar itens da planilha excel (CSV) do despachante
/*/
User Function ZEICF035()
	Local cTitulo1  := "Selecione o arquivo para Carga "
	Local cExtens   := "Arquivo CSV | *.CSV"
	Local cMainPath := "C:\"
	Local cArqLog   := ""
	Private _cLog 	:= ""
	Private _cCod 	:= ""
	Public _cFile035:= ""

	////U_ZGENUSER( <ID User> , <"NOME DA FUNcaO"> , <.F.=Nao Exibe Msg; .T.=Exibe Msg> )
	//IF U_ZGENUSER( RetCodUsr() ,"ZEICF035" ,.T.) = .F.
	//	RETURN Nil
	//ENDIF

	_cFile035 := cGetFile(cExtens,cTitulo1,,cMainPath,.T.)

	If !File(_cFile035)
		MsgAlert("Arquivo CSV: " + _cFile035 + " nao localizado","[ZEICF035] - Atencao")
	Else

		Processa({|| ZEICF035B(_cFile035,@cArqLog)}, "[ZEICF035] - Carga de Dados.", "Aguarde .... Realizando a carga dos registros...." )

	Endif

Return Nil


/*/
	{Protheus.doc} ZEICF035
	@param
	@author Antonio Oliveira ZCOMF35B
	@version P12.1.23
	@since 25/05/2026
	@return NIL
	@obs e chamdo pelo PE IDI154MNU_PE cria opcos: Importa Itens
	@project
	@history Importar itens da planilha excel (CSV) do despachante
/*/
Static Function ZEICF035B(_cFile035,cArqLog)
	Local cSeparador     := ";" // Separador do arquivo
	Local aDados         := {} // Array dos dados da linha do laco

	//Local _nPos          := 0

	Private _cFil  	     := FWCodFil()
	Private _cInvoice    := ""
	Private _cProduto    := ""
	Private aArea        := GetArea()
	Private nQtdent      := 0
	Private nAchou       := 0
	Private lErroGer

    Private _aStruLog  := {}
    Private _aErro     := {}
    Private _nPos      := 0
    Private _cLog 	   := ""
	Private _aLog      := {}

	Public aDadosLi      := {}
	Public _nCtItem      := 0
	Public _nLinAc       := 0

	ProcRegua(311)    //311
	IncProc()
	FT_FUSE(_cFile035)
	FT_FGOTOP()
	//FT_FSKIP()

	//aTemp	:= aClone(aCols[1])

    AADD(_aStruLog,{"LOG","C",280,0})
    AADD(_aStruLog,{"COD","C",023,0}) 

    _cArqTRB   := Criatrab(_aStruLog,.T.)
	_cIndice   := CriaTrab(Nil,.F.)
    _cChaveInd := "COD"

	If Select("TRB1") > 0
		dbSelectArea("TRB1")
		dbCloseArea()
        TCDelFile(_cArqTRB)
	EndIf

    dbCreate( _cArqTRB , _aStruLog , "TOPCONN" )
	dbUseArea( .T., __LocalDriver, _cArqTRB , "TRB1", .F., .F. )
    dbCreateIndex( _cArqTRB ,_cChaveInd )

	While !FT_FEOF()
		cLinha	:= FT_FREADLN()

		aDados	:= Separa(cLinha,cSeparador)
		
		IF _nLinAc = 0 
			If UPPER(alltrim(aDados[4])) == "CÓDIGO" .OR. UPPER(alltrim(aDados[4])) == "CODIGO"
				FT_FSKIP()
				_nLinAc++
				Loop
			Else
				MsgInfo("[ZEICF035] Erro na estrutura do arquivo ")
				_lErro := .T.
				Break		
			EndIf
		ELSE
		
			aadd(aDadosLi, aClone(aDados))

			FT_FSKIP(1)
			IncProc()

		ENDIF
	EndDo

	FT_FUSE()

	lErroGer := U_Val_Colunas()  


	IMPEXC()  //Imprime LOG

	RestArea(aArea)

Return()


/*/
	{Protheus.doc} ZEICF035
	@param
	@author Antonio Oliveira Val_Colunas
	@version P12.1.23
	@since 25/05/2026
	@return NIL
	@obs e chamdo pelo PE IDI154MNU_PE
	@project
	@history Importar itens da planilha excel (CSV) do despachante
/*/

User Function Val_Colunas()
//Planilha X Campos do processo 
	Local _nX        := 0
	Local _cQry      := ""
	Local _cQryP     := ""
	Local _lItem     := .F.
    Local qryIt      := GetNextAlias()
	Local _cAliasQry := GetNextAlias()
	Local _cFilial   := SUBSTR(SW6->W6_FILIAL, 1, 6)
	Local _cHawb     := SW6->W6_HAWB
    Local aCampos    := {}
	Local cArqTrb
    Local cIndice1   := ""

	//Criar a tabela temporária
	AAdd(aCampos,{"TR_PRODUTO"  ,"C",030,0}) 
	AAdd(aCampos,{"TR_QTDE"  	,"C",011,0}) 
	AAdd(aCampos,{"TR_PESO"     ,"C",011,0})
	AAdd(aCampos,{"TR_QTPESO"   ,"C",011,0})
	AAdd(aCampos,{"TR_PERII"    ,"C",011,0})
	AAdd(aCampos,{"TR_PERIPI"   ,"C",011,0})	
	AAdd(aCampos,{"TR_PERPIS"   ,"C",011,0})
	AAdd(aCampos,{"TR_PERCOF"   ,"C",011,0})
	AAdd(aCampos,{"TR_YDPIPI"   ,"C",011,0})
	AAdd(aCampos,{"TR_YDPPIS"   ,"C",011,0})
	AAdd(aCampos,{"TR_YDPCOF"   ,"C",011,0})
	AAdd(aCampos,{"TR_YDRII"    ,"C",011,0})
	AAdd(aCampos,{"TR_ALICMS"   ,"C",011,0})
	AAdd(aCampos,{"TR_RECOSW8"  ,"C",011,0})

    ASort(aDadosLi)

	If Select( (_cAliasQry) ) > 0
		(_cAliasQry)->(DbCloseArea())
	EndIf

	//Se o alias estiver aberto, fechar para evitar erros com alias aberto
	If (Select("TRB") <> 0)
		dbSelectArea("TRB")
		TRB->(dbCloseArea())
	Endif

	cArqTrb  := CriaTrab(aCampos,.T.)
	cIndice1 := Alltrim(CriaTrab(,.F.))
	cIndice1 := Left(cIndice1,5) + Right(cIndice1,2) + "A"

	If File(cIndice1+OrdBagExt())
		FErase(cIndice1+OrdBagExt())
	EndIf
			
	dbUseArea(.T.,,cArqTrb,"TRB",Nil,.F.)
	IndRegua("TRB", cIndice1, "TR_PRODUTO" ,,, "Indice Produto...")

	//Fecha todos os índices da área de trabalho corrente.
	dbClearIndex()

	//Acrescenta uma ou mais ordens de determinado índice de ordens ativas da área de trabalho.
	dbSetIndex(cIndice1+OrdBagExt())

	_cQry := " Select W8_COD_I Produto,TO_CHAR(W7_QTDE,'999990.99') QTDE, "
	_cQry += " TO_CHAR(W7_PESO,'999990.99') PESO, "
	_cQry += " TO_CHAR((W7_QTDE*W7_PESO),'999990.99') QTPESO, "
	_cQry += " W8_TEC,TO_CHAR(EIB_PERII,'999990.99') PERII,   "
	_cQry += " TO_CHAR(EIB_PERIPI,'999990.99') PERIPI, "
	_cQry += " TO_CHAR(EIB_PERPIS,'999990.99') PERPIS, "
	_cQry += " TO_CHAR(EIB_PERCOF,'999990.99') PERCOF, "
	_cQry += " EIB.EIB_OPERA,EIB.EIB_CFO, "
	_cQry += " TO_CHAR(YD_PER_IPI,'999990.99') YDPERIPI, "
	_cQry += " TO_CHAR(YD_PER_PIS,'999990.99') YDPERPIS, "
	_cQry += " TO_CHAR(YD_PER_COF,'999990.99') YDPERCOF, "
	_cQry += " TO_CHAR(YD_PER_II,'999990.99') YDPERII,   "
	_cQry += " TO_CHAR(WZ_AL_ICMS,'999990.99') ALICMS,   "
	_cQry += " TO_CHAR(SW8.R_E_C_N_O_,'999990999') RECOSW8, "
	_cQry += " TO_CHAR(SYD.R_E_C_N_O_,'999990999') RECOSYD, "
	_cQry += " TO_CHAR(SWZ.R_E_C_N_O_,'999990999') RECOSWZ, "
	_cQry += " TO_CHAR(SW7.R_E_C_N_O_,'999990999') RECOSW7 "			 
	_cQry += "		FROM " + RetSqlName("SW82") + " SW8 " 
	_cQry += "		   LEFT JOIN " + RetSqlName("SW7") + " SW7 "
	_cQry += "		      ON SW8.W8_FILIAL   = SW7.W7_FILIAL   "
	_cQry += "		      AND SW8.W8_HAWB    = SW7.W7_HAWB     "
	_cQry += "		      AND SW8.W8_COD_I   = SW7.W7_COD_I    "
	_cQry += "		      AND SW8.W8_POSICAO = SW7.W7_POSICAO  "
	_cQry += "		      AND SW8.W8_TEC     = SW7.W7_NCM      "
	_cQry += "		      AND SW7.D_E_L_E_T_ = ' '             "
	_cQry += "		   LEFT JOIN " + RetSqlName("SYD") + " SYD "
	_cQry += "		      ON SW8.W8_TEC      = SYD.YD_TEC      "
	_cQry += "		      AND SW8.W8_EX_NCM  = SYD.YD_EX_NCM   "
	_cQry += "		      AND SYD.D_E_L_E_T_ = ' '             "
	_cQry += "		   LEFT JOIN " + RetSqlName("EIB") + " EIB "
	_cQry += "		      ON EIB.EIB_FILIAL    = SW8.W8_FILIAL "
	_cQry += "		      AND EIB.EIB_HAWB     = SW8.W8_HAWB   "
	_cQry += "		      AND EIB.EIB_POSIPI   = SW8.W8_TEC    "
	_cQry += "		      AND EIB.D_E_L_E_T_   = ' '           "
	_cQry += "		   LEFT JOIN " + RetSqlName("SWZ") + " SWZ "
	_cQry += "		      ON SWZ.WZ_FILIAL     = SW8.W8_FILIAL "
	_cQry += "		      AND SWZ.WZ_CFO       = EIB.EIB_CFO   "
	_cQry += "		      AND SWZ.WZ_OPERACA   = EIB.EIB_OPERA "
	_cQry += "		      AND SWZ.D_E_L_E_T_   = ' '           "
	_cQry += "	WHERE SW8.D_E_L_E_T_ = ' '              "  		
	_cQry += "		AND SW8.W8_HAWB  = '" + _cHawb + "'"  
	_cQry += "		AND SUBSTR(SYD.YD_FILIAL, 1, 6)  = '" + _cFilial + "'"   //Filial+cfpo+operação
	_cQry += "	GROUP BY " 
	_cQry += "		W8_COD_I,W7_QTDE,W7_PESO,(W7_QTDE*W7_PESO),W8_TEC,EIB_PERII,EIB_PERIPI,EIB_PERPIS,EIB_PERCOF, "
	_cQry += "		EIB.EIB_OPERA,EIB.EIB_CFO,YD_PER_IPI,YD_PER_PIS,YD_PER_COF,YD_PER_II,WZ_AL_ICMS,SW8.R_E_C_N_O_,"
	_cQry += "		SYD.R_E_C_N_O_, SWZ.R_E_C_N_O_, SW7.R_E_C_N_O_ "
	_cQry += "	ORDER BY W8_COD_I"
	_cQry := ChangeQuery(_cQry)
	dbUseArea( .T., "TOPCONN", TcGenQry( ,, _cQry ), _cAliasQry, .F., .T. )

	While !(_cAliasQry)->(Eof())
		If RecLock("TRB",.t.)
			TR_PRODUTO  := (_cAliasQry)->Produto
			TR_QTDE     := (_cAliasQry)->QTDE
			TR_PESO     := (_cAliasQry)->PESO
			TR_QTPESO   := (_cAliasQry)->QTPESO
			TR_PERII    := (_cAliasQry)->PERII
			TR_PERIPI   := (_cAliasQry)->PERIPI
			TR_PERPIS   := (_cAliasQry)->PERPIS
			TR_PERCOF   := (_cAliasQry)->PERCOF
			TR_YDPERIPI := (_cAliasQry)->YDPERIPI
			TR_YDPERPIS := (_cAliasQry)->YDPERPIS
			TR_YDPERCOF := (_cAliasQry)->YDPERCOF
			TR_YDPERII  := (_cAliasQry)->YDPERII
			TR_ALICMS   := (_cAliasQry)->ALICMS				
			TR_RECOSW8  := (_cAliasQry)->RECOSW8
			TRB->(MsUnLock())
		Endif

		(_cAliasQry)->(dbSkip())
	EndDo

	For _nX := 1 to Len(aDadosLi)
		_cCod     := aDadosLi[_nX][4]

		If (Select("qryIt") <> 0 )
			dbSelectArea("qryIt")
			dbCloseArea()
		Endif

		_cQryP   := "SELECT SB1.B1_COD FROM " + RetSqlName("SB1") + " SB1"
		_cQryP   += " WHERE " 
		_cQryP   += "    SB1.B1_FILIAL        = '" + Substr(_cFil,1,6) + "'" 
		_cQryP   += "    AND TRIM(SB1.B1_COD) = '" + _cCod + "'"  
		_cQryP   += "    AND SB1.D_E_L_E_T_   = ' ' "

		_cQryP := ChangeQuery(_cQryP)
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,_cQryP),"qryIt",.T.,.T.)
		dbSelectArea("qryIt")    
		qryIt->(dbGoTop())

		While qryIt->(!Eof()) 
			_lItem := .T. 
			qryIt->(DbSkip()) 
		ENDDO

		If Empty(_cCod) .OR. Valtype(_cCod) <> 'C' ;
			.OR. _cCod = "0,000000"
			Loop 
		Endif

		//_lItem := .F.

		//If !_lItem
		//	_cLog := "[ZEICF035] Produto: " + Alltrim(_TProd) + "  nao cadastrado, Linha: " + Alltrim(Str(_nX)) + " Corrigir e refazer."
		//	GERLOG()
			// MsgInfo("[ZEICF035] Produto: " + Alltrim(_TProd) + "  nao cadastrado, Linha: " + Alltrim(Str(_nX)) + " Corrigir e refazer.")
		//	_lErro := .T.
		//EndIf

		TRB->(DbSetOrder(1))
		If (!TRB->(DbSeek(_cCod)) .OR. Empty(Alltrim(aDadosLi[_nX][4])))
			MsgInfo("Código difere com o da Invoice "+aDadosLi[_nX][4],"Atenção")
			GERLOG()
			LOOP
		EndIf

		IF Alltrim(aDadosLi[_nX][6]) <> (_cAliasQry)->W8_TEC
			
			IF RecLock("SW8", .F.)
				SW8->W8_TEC := Alltrim(aDadosLi[_nX][6])
				SW8->( MsUnLock() )  
			ENDIF
			_cLog :=  Alltrim(_cCod)+" NCM difere com o da Invoice " + aDadosLi[_nX][6] + " Registro ALTERADO! " + (_cAliasQry)->RECOSW8
			GERLOG()
		ENDIF	

		IF VAL(aDadosLi[_nX][16]) <> Val(Alltrim((_cAliasQry)->YDPERIPI))   
			//MsgInfo("Per_IPI difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][16]),"999.99"),"Atenção")
            ZYD->(DbGoto(RECOSYD))
			IF RecLock("SYD", .F.)
				SYD->YD_PER_IPI := VAL(aDadosLi[_nX][16])
				SYD->( MsUnLock() )  
			ENDIF
			_cLog :=  Alltrim(_cCod)+" Per_IPI difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][16]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)->RECOSW8
			GERLOG()				
		ENDIF
				IF VAL(aDadosLi[_nX][20]) <> Val(Alltrim((_cAliasQry)->YDPERPIS))   
			//MsgInfo("Per_PIS difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][20]),"999.99"),"Atenção")
			IF RecLock("SYD", .F.)
				SYD->YD_PER_PIS := VAL(aDadosLi[_nX][20])
				SYD->( MsUnLock() )  
			ENDIF
			_cLog :=  Alltrim(_cCod)+" Per_PIS difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][20]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)->RECOSW8
			GERLOG()	
		ENDIF
		IF VAL(aDadosLi[_nX][22]) <> Val(Alltrim((_cAliasQry)->YDPERCOF))   
			//MsgInfo("Per_COF difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][22]),"999.99"),"Atenção")
			IF RecLock("SYD", .F.)
				SYD->YD_PER_COF := VAL(aDadosLi[_nX][22])
				SYD->( MsUnLock() )  
			ENDIF
			_cLog :=  Alltrim(_cCod)+" Per_COF difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][22]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)->RECOSW8
			GERLOG()
		ENDIF
		IF VAL(aDadosLi[_nX][36]) <> Val(Alltrim((_cAliasQry)->YDPERII))   
			//MsgInfo("Per_II difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][36]),"999.99"),"Atenção")
			IF RecLock("SYD", .F.)
				SYD->YD_PER_II := VAL(aDadosLi[_nX][36])
				SYD->( MsUnLock() )  
			ENDIF
			_cLog :=  Alltrim(_cCod)+" Per_II difere com o da Mercosul  " + Transform(Val(aDadosLi[_nX][36]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)->RECOSW8
			GERLOG()
		ENDIF
		IF VAL(aDadosLi[_nX][07]) <> Val(Alltrim((_cAliasQry)->ALICMS))   
			//MsgInfo("Al_ICMs difere com o da Operação " + Transform(Val(aDadosLi[_nX][4]),"999.99"),"Atenção")
            SWZ->(DbGoto(RECOSWZ))
			IF RecLock("SWZ", .F.)
				SWZ->WZ_AL_ICMS := VAL(aDadosLi[_nX][07])
				SWZ->( MsUnLock() )  
			ENDIF
			_cLog :=  Alltrim(_cCod)+" Al_ICMs difere com o da Operação " + Transform(Val(aDadosLi[_nX][4]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)->RECOSW8
			GERLOG()	
		ENDIF
        SW7->(DbGoto(RECOSW7))
		IF VAL(aDadosLi[_nX][32]) <> Val(Alltrim((_cAliasQry)->PESO))   
			//MsgInfo("Peso difere com o da Declaração de Importação " + Transform(Val(aDadosLi[_nX][32]),"999.99"),"Atenção")
			IF RecLock("SW7", .F.)
				SW7->W7_PESO := VAL(aDadosLi[_nX][32])
				SW7->( MsUnLock() )  
			ENDIF
			_cLog :=  Alltrim(_cCod)+" Peso difere com o da Declaração de Importação " + Transform(Val(aDadosLi[_nX][32]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)->RECOSW8
			GERLOG()
		ENDIF
	Next
		
Return()


/*/{Protheus.doc} ZEICF035
Importar itens da planilha excel (CSV) do despachante
@param  	 
@author 	A. Oliveira
@version  	P12.1.25
@since  	25/05/2026
@return  	NIL
@obs        Importar itens da planilha excel (CSV) do despachante
@project
@history
/*/
Static Function GERLOG()
    dbSelectArea("TRB1")
    If !dbSeek(_cLog)
        RecLock("TRB1",.T.)
        TRB1->COD          := _cCod  
        TRB1->LOG          := Alltrim(_cLog)
        TRB1->( msUnlock() )
    Endif

Return()


/*Importar itens da planilha excel (CSV) do despachante
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	25/05/2026
@return  	NIL
@obs        Imprime Log das Inconsistencias encontradas
@project
@history
/*/
Static Function IMPEXC()
    Local oReport
    Private _cQuebra := " "

    If TRepInUse()	//verifica se relatorios personalizaveis esta disponivel
        oReport := ReportDef()
        oReport:SetTotalInLine(.F.)
        oReport:PrintDialog()
    EndIf

Return()


/*/{Protheus.doc} ZEICF035
Importar itens da planilha excel (CSV) do despachante
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	25/05/2026
@return  	NIL
@obs        Impressão Log das Inconsistencias encontradas
@project
@history
/*/
Static Function ReportDef()
    Local oReport
    Local oSection1

    oReport := TReport():New("ZEICF035","Log - ZEICF035",,{|oReport| PrintReport(oReport)},"Este relatorio irá imprimir Log")

    oSection1 := TRSection():New(oReport,OemToAnsi("Log - ZEICF035"),{"TRB"})
    //oSection1 := TRSection():New(oReport,OemToAnsi("Cod"),{"TRB"})
    TRCell():New(oSection1,"LOG","TRB1","LOG","@!",280)
    //TRCell():New(oSection1,"Cod","TRB1","Cod","@!",060)

    oSection1:Cell("LOG")    :SetHeaderAlign("RIGHT")
    //oSection1:Cell("Código") :SetHeaderAlign("RIGHT")

Return oReport


/*/{Protheus.doc} ZEICF035
Importar itens da planilha excel (CSV) do despachante
@param  	 
@author 	A. Oliveira
@version  	P12.1.25
@since  	25/05/2026
@return  	NIL
@obs        Processo de Impressão Log das Inconsistencias encontradas
@project
@history
/*/
Static Function PrintReport(oReport)

    Local oSection1 := oReport:Section(1)
    oSection1:SetTotalInLine(.F.)
    oSection1:SetTotalText("Total Geral  ")  // Imprime Titulo antes do Totalizador da Seção
    oReport:OnPageBreak(,.T.)

// Impressao da Primeira secao
    DbSelectArea("TRB1")
    DbGoTop()

    oReport:SetMeter(RecCount())
    oSection1:Init()
    While  !Eof()
        If oReport:Cancel()
            Exit
        EndIf
        oSection1:PrintLine()

        DbSelectArea("TRB1")
        DbSkip()
        oReport:IncMeter()
    EndDo
    oSection1:Finish()

Return


/*---------------------------------------------------------------------------------------
{Protheus.doc} GeraVBS
Conversao do XLSX para TXT Tab Delimited via VBS na maquina do usuario

@class		Nenhum
@from 		Nenhum
@param    	Nenhum
@attrib    	Nenhum
@protected  Nenhum
@author     A. Oliveira
@version    P.12
@since      12/09/2023
@return    	Nenhum
@sample   	Nenhum
@obs      	Nenhum
@project    Nenhum
@menu    	Nenhum
@history    Nenhum
---------------------------------------------------------------------------------------*/
Static Function GeraVBS(cDiretorio) 
Local cScript    := ""
Local cArquivo   := cDiretorio
Local cDrive     := ""
Local cNome      := ""
Local cExtensao  := ""

// Somente prosseguir se o arquivo ainda não estiver no formato TXT Tab Delimited:

SplitPath( cArquivo, @cDrive, @cDiretorio, @cNome, @cExtensao )

cScript += 'if WScript.Arguments.Count < 2 Then'+Chr(13)
cScript += '    WScript.Echo "Please specify the source and the destination files. Usage: ExcelToCsv <xls/xlsx source file> <csv destination file>"'+Chr(13)
cScript += '    Wscript.Quit'+Chr(13)
cScript += 'End If'+Chr(13)
cScript += ''+Chr(13)
cScript += 'txt_format = -4158'+Chr(13)
cScript += ''+Chr(13)
cScript += 'Set objFSO = CreateObject("Scripting.FileSystemObject")'+Chr(13)
cScript += ''+Chr(13)
cScript += 'src_file = objFSO.GetAbsolutePathName(Wscript.Arguments.Item(0))'+Chr(13)
cScript += 'dest_file = objFSO.GetAbsolutePathName(WScript.Arguments.Item(1))'+Chr(13)
cScript += ''+Chr(13)
cScript += 'Dim oExcel'+Chr(13)
cScript += 'Set oExcel = CreateObject("Excel.Application")'+Chr(13)
cScript += ''+Chr(13)
cScript += 'Dim oBook'+Chr(13)
cScript += 'Set oBook = oExcel.Workbooks.Open(src_file)'+Chr(13)
cScript += ''+Chr(13)
cScript += 'oBook.SaveAs dest_file, txt_format'+Chr(13)
cScript += ''+Chr(13)
cScript += 'oBook.Close False'+Chr(13)
cScript += 'oExcel.Quit'+Chr(13)

MemoWrite( cDrive+cDiretorio+"xls2txt.vbs", cScript )

cNome := StrTran(cNome," ","")

__CopyFile( cArquivo, cDrive+cDiretorio+"p_"+cNome+cExtensao )

shellExecute( "Open", cDrive+cDiretorio+"xls2txt.vbs", "p_"+cNome+cExtensao+" t_"+cNome+cExtensao, cDrive+cDiretorio, 1 )

Sleep(4000) // esperar 4 segundos para o excel ser finalizado

__CopyFile( cDrive+cDiretorio+cNome+cExtensao, cArquivo )

Ferase(cDrive+cDiretorio+"p_"+cNome+cExtensao)
Ferase(cDrive+cDiretorio+"xls2txt.vbs")

Return(cDrive+cDiretorio+"t_"+cNome+cExtensao)
