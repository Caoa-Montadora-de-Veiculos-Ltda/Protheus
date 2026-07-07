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
	Local nPosPesq       := 4 //Coluna de código na planilha

	Private _cFil  	     := FWCodFil()
	Private _cInvoice    := ""
	Private _cProduto    := ""
	Private aItsoma      := {}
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
				Loop
			Else
				MsgInfo("[ZEICF035] Erro na estrutura do arquivo ")
				_lErro := .T.		
			EndIf
			_nLinAc++
		ELSE
		
		aadd(aDadosLi, aClone(aDados))

		FT_FSKIP(1)
		IncProc()
	EndDo

	FT_FUSE()

	lErroGer := CompacItem(aDadosli,nPosPesq,aItsoma)  //Somar itens identicos + divisao 200

	RestArea(aArea)

Return()


/*/
	{Protheus.doc} ZEICF035
	@param
	@author Antonio Oliveira CompacItem
	@version P12.1.23
	@since 25/05/2026
	@return NIL
	@obs e chamdo pelo PE IDI154MNU_PE
	@project
	@history Importar itens da planilha excel (CSV) do despachante
/*/
Static Function CompacItem(aDadosli,nPosPesq,aItsoma)
	Local _cItemPesq := ""
    Local _TProd     := ""
	Local _nPos      := 0
	Local _nSoma     := 0
	Local _nX        := 0
	Private _lErro   := .F.

	ASORT(aDadosli, , , { | x,y | x[nPosPesq] < y[nPosPesq] } )
	_cItemPesq := PadR( AllTrim( aDadosLi[1][nPosPesq] ) , TamSX3( "W8_COD_I" )[1]," ")
	
	For _nX := 1 to len(aDadosLi)
	    _TProd  := Alltrim(Padr(aDadosLi[_nX][04], TamSx3("W8_COD_I")[1], " "))
	    If Empty(_TProd) .OR. Valtype(_TProd) <> 'C' ;
		    .OR. _TProd = "0,000000"
            Loop 
		Endif
		_lErro := Valida_CSV(_nX,_TProd)    //Validacos
		_nPos  := 0
		If _lErro
			Exit
		EndIf
		_nPos := ASCAN(aItsoma, {|x| x[5] == (aDadosLi[_nX][7] + aDadosLi[_nX][6]) })
		IF _nPos <> 0 //:= ASCAN(aItsoma, {|x| x[5] == (aDadosLi[_nX][7] + aDadosLi[_x][6]) })
			_nSoma := Val(aItsoma[_nPos][2]) + Val(aDadosLi[_nX][12])   //  era 9  incluÃƒÂ­do em 26/01/2026 aDadosLi[_x][12]
			aItsoma[_nPos][2] := ALLTRIM(STR(_nSoma))        //aDadosLi[nAux][9]
		else
			AADD(aItsoma, {aDadosLi[_nX][7], aDadosLi[_nX][9], aDadosLi[_nX][11],aDadosLi[_nX][6],(aDadosLi[_nX][7]+aDadosLi[_nX][6]),aDadosLi[_nX][12]})   //  incluÃƒÂ­do em 26/01/2026 aDadosLi[_x][12]
		endif
	next _nX

Return(_lErro)


/*/
{Protheus.doc} ZCOMF051
@param
@author Antonio Oliveira Valida_CSV
@version P12.1.23
@since 27/04/2023
@return NIL
@obs e chamdo pelo PE IDI154MNU_PE 
@project
@history Funcao para validar a importacao do CSV
/*/
Static Function Valida_CSV(_nX,_TProd)
Local _lItem := .F.
Local _cQryP := " "
Local qryIt  := GetNextAlias()

    If (Select("qryIt") <> 0 )
        dbSelectArea("qryIt")
        dbCloseArea()
    Endif

	_cQryP   := "SELECT SB1.B1_COD FROM " + RetSqlName("SB1") + " SB1"
    _cQryP   += " WHERE " 
    _cQryP   += "    SB1.B1_FILIAL        = '" + Substr(_cFil,1,6) + "'" 
    _cQryP   += "    AND TRIM(SB1.B1_COD) = '" + _TProd  + "'"  
    _cQryP   += "    AND SB1.D_E_L_E_T_   = ' ' "

    _cQryP := ChangeQuery(_cQryP)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,_cQryP),"qryIt",.T.,.T.)
    dbSelectArea("qryIt")    
    qryIt->(dbGoTop())

    While qryIt->(!Eof()) 
        _lItem := .T. 
        qryIt->(DbSkip()) 
    ENDDO

    If !_lItem
	    _cLog := "[ZEICF035] Produto: " + Alltrim(_TProd) + "  nao cadastrado, Linha: " + Alltrim(Str(_nX)) + " Corrigir e refazer."
        GERLOG()
        // MsgInfo("[ZEICF035] Produto: " + Alltrim(_TProd) + "  nao cadastrado, Linha: " + Alltrim(Str(_nX)) + " Corrigir e refazer.")
        _lErro := .T.
    EndIf

	_lItem := .F. 

    U_Val_Colunas()

	IMPEXC()

Return(_lErro)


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
	Local _cAliasQry := GetNextAlias()
	Local _cFilial   := SUBSTR(SW6->W6_FILIAL, 1, 6)
	Local _cHawb     := SW6->W6_HAWB 

    ASort(aDadosLi)

		If Select( (_cAliasQry) ) > 0
			(_cAliasQry)->(DbCloseArea())
		EndIf
			
		_cQry := " Select W8_COD_I,TO_CHAR(W7_QTDE,'999990.99') QTDE, "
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
		_cQry += " TO_CHAR(SW8.W8_RECNO,'999990999') RECOSW8 "		 
		_cQry += "		FROM " + RetSqlName("SW82") + " SW8 " 
		_cQry += "		LEFT JOIN " + RetSqlName("SW7") + " SW7 "
		_cQry += "		ON SW8.W8_FILIAL   = SW7.W7_FILIAL  "
		_cQry += "		AND SW8.W8_HAWB    = SW7.W7_HAWB    "
		_cQry += "		AND SW8.W8_COD_I   = SW7.W7_COD_I   "
		_cQry += "		AND SW8.W8_POSICAO = SW7.W7_POSICAO "
		_cQry += "		AND SW8.W8_TEC     = SW7.W7_NCM     "
		_cQry += "		AND SW7.D_E_L_E_T_ = ' '            "
		_cQry += "		LEFT JOIN " + RetSqlName("SYD") + " SYD "
		_cQry += "		ON SW8.W8_TEC      = SYD.YD_TEC     "
		_cQry += "		AND SW8.W8_EX_NCM  = SYD.YD_EX_NCM  "
		_cQry += "		AND SYD.D_E_L_E_T_ = ' '            "
		_cQry += "		LEFT JOIN " + RetSqlName("EIB") + " EIB "
		_cQry += "		ON EIB.EIB_FILIAL    = SW8.W8_FILIAL "
		_cQry += "		AND EIB.EIB_HAWB     = SW8.W8_HAWB   "
		_cQry += "		AND EIB.EIB_POSIPI   = SW8.W8_TEC    "
		_cQry += "		AND EIB.D_E_L_E_T_   = ' '           "
		_cQry += "		LEFT JOIN " + RetSqlName("SWZ") + " SWZ "
		_cQry += "		ON SWZ.WZ_FILIAL     = SW8.W8_FILIAL    "
		_cQry += "		AND SWZ.WZ_CFO       = EIB.EIB_CFO      "
		_cQry += "		AND SWZ.WZ_OPERACA   = EIB.EIB_OPERA    "
		_cQry += "		AND SWZ.D_E_L_E_T_   = ' '              "
		_cQry += "		WHERE SW8.D_E_L_E_T_ = ' '              "  		
		_cQry += "			AND SW8.W8_HAWB  = '" + _cHawb + "'"  
		_cQry += "			AND SUBSTR(SYD.YD_FILIAL, 1, 6)  = '" + _cFilial + "'"   //Filial+cfpo+operação
		_cQry += "		GROUP BY " 
		_cQry += "		W8_COD_I,W7_QTDE,W7_PESO,(W7_QTDE*W7_PESO),W8_TEC,EIB_PERII,EIB_PERIPI,EIB_PERPIS,EIB_PERCOF, "
		_cQry += "		EIB.EIB_OPERA,EIB.EIB_CFO,YD_PER_IPI,YD_PER_PIS,YD_PER_COF,YD_PER_II,WZ_AL_ICMS"
		_cQry += "		ORDER BY W8_COD_I"
	    _cQry := ChangeQuery(_cQry)
		dbUseArea( .T., "TOPCONN", TcGenQry( ,, _cQry ), _cAliasQry, .F., .T. )

        While !(_cAliasQry)->(Eof())
			
			For _nX := 1 to Len(aDadosLi)
                nPERIPI   := VAL(aDadosLi[_nX][16])
                nALICMS   := VAL(aDadosLi[_nX][07])
                nYDPERPIS := VAL(aDadosLi[_nX][20])
                nYDPERCOF := VAL(aDadosLi[_nX][22])
                nPESO     := VAL(aDadosLi[_nX][32])
                nYDPERII  := VAL(aDadosLi[_nX][36])

				IF Alltrim(aDadosLi[_nX][4]) <> (_cAliasQry)->W8_COD_I  
					MsgInfo("Código difere com o da Invoice "+aDadosLi[_nX][4],"Atenção")
                    GERLOG()
				ENDIF

				IF Alltrim(aDadosLi[_nX][6]) <> (_cAliasQry)->W8_TEC  
					_cLog := "[ZPECF044] - NCM difere com o da Invoice " + aDadosLi[_nX][6] + " Registro ALTERADO! " + (_cAliasQry)-RECOSW8
                    GERLOG()
				ENDIF	

				IF nPERIPI <> Val(Alltrim((_cAliasQry)->YDPERIPI))   
					//MsgInfo("Per_IPI difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][16]),"999.99"),"Atenção")
					_cLog := "[ZPECF044] - Per_IPI difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][16]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)-RECOSW8
                    GERLOG()				
				ENDIF

				IF nALICMS <> Val(Alltrim((_cAliasQry)->ALICMS))   
					//MsgInfo("Al_ICMs difere com o da Operação " + Transform(Val(aDadosLi[_nX][4]),"999.99"),"Atenção")
					_cLog := "[ZPECF044] - Al_ICMs difere com o da Operação " + Transform(Val(aDadosLi[_nX][4]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)-RECOSW8
                    GERLOG()	
				ENDIF
				IF nYDPERPIS <> Val(Alltrim((_cAliasQry)->YDPERPIS))   
					//MsgInfo("Per_PIS difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][20]),"999.99"),"Atenção")
					_cLog := "[ZPECF044] - Per_PIS difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][20]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)-RECOSW8
                    GERLOG()	
				ENDIF
				IF nYDPERCOF <> Val(Alltrim((_cAliasQry)->YDPERCOF))   
					//MsgInfo("Per_COF difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][22]),"999.99"),"Atenção")
					_cLog := "[ZPECF044] - Per_COF difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][22]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)-RECOSW8
                    GERLOG()
				ENDIF
				IF nPESO <> Val(Alltrim((_cAliasQry)->PESO))   
					//MsgInfo("Peso difere com o da Declaração de Importação " + Transform(Val(aDadosLi[_nX][32]),"999.99"),"Atenção")
					_cLog := "[ZPECF044] - Peso difere com o da Declaração de Importação " + Transform(Val(aDadosLi[_nX][32]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)-RECOSW8
                    GERLOG()
				ENDIF
				IF nYDPERII <> Val(Alltrim((_cAliasQry)->YDPERII))   
					//MsgInfo("Per_II difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][36]),"999.99"),"Atenção")
					_cLog := "[ZPECF044] - Per_II difere com o da Mercosul  " + Transform(Val(aDadosLi[_nX][36]),"999.99") + " Registro ALTERADO! " + (_cAliasQry)-RECOSW8
                    GERLOG()
				ENDIF


				IF Empty(Alltrim(aDadosLi[_nX][4]))
					LOOP
				ENDIF

			Next
		
			(_cAliasQry)->(dbSkip())
		EndDo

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
        TRB1->LOG          := _cLog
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

    oReport := TReport():New("IMPEXC","Log",,{|oReport| PrintReport(oReport)},"Este relatorio irá imprimir Log")

    oSection1 := TRSection():New(oReport,OemToAnsi("Log"),{"TRB"})

    TRCell():New(oSection1,"LOG","TRB1","LOG","@!",280)
    //TRCell():New(oSection1,"NOTA","TRB1","NOTA",PesqPict("LOG","NOTA"),TamSX3("F1_DOC")[1],/*lPixel,{|| (TRB1)->NOTA }*/)

    oSection1:Cell("LOG")  :SetHeaderAlign("RIGHT")
    //oSection1:Cell("NOTA") :SetHeaderAlign("RIGHT")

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
