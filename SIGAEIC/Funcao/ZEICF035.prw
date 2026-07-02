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

	Public aDadosLi      := {}
	Public _nCtItem      := 0
	Public _nLinAc       := 0

	ProcRegua(311)    //311
	IncProc()
	FT_FUSE(_cFile035)
	FT_FGOTOP()
	//FT_FSKIP()

	//aTemp	:= aClone(aCols[1])

	While !FT_FEOF()
		cLinha	:= FT_FREADLN()

		aDados	:= Separa(cLinha,cSeparador)
		If UPPER(alltrim(aDados[4])) == "CÓDIGO" .OR. UPPER(alltrim(aDados[4])) == "CODIGO"
			FT_FSKIP()
			Loop
		EndIf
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
		_nPos := 0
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
@obs e chamdo pelo PE MA140BUT_PE 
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
        MsgInfo("[ZEICF035] Produto: " + Alltrim(_TProd) + "  nao cadastrado, Linha: " + Alltrim(Str(_nX)) + " Corrigir e refazer.")
        _lErro := .T.
    EndIf

	_lItem := .F. 

    U_Val_Colunas()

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
		_cQry += " TO_CHAR(WZ_AL_ICMS,'999990.99') ALICMS    " 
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
				ENDIF

				IF Alltrim(aDadosLi[_nX][6]) <> (_cAliasQry)->W8_TEC  
					MsgInfo("NCM difere com o da Invoice "+aDadosLi[_nX][6],"Atenção")
				ENDIF	

				IF nPERIPI <> Val(Alltrim((_cAliasQry)->YDPERIPI))   
					MsgInfo("Per_IPI difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][16]),"999.99"),"Atenção")
				ENDIF

				IF nALICMS <> Val(Alltrim((_cAliasQry)->ALICMS))   
					MsgInfo("Al_ICMs difere com o da OperaÃ§Ã£o " + Transform(Val(aDadosLi[_nX][4]),"999.99"),"Atenção")
				ENDIF
				IF nYDPERPIS <> Val(Alltrim((_cAliasQry)->YDPERPIS))   
					MsgInfo("Per_PIS difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][20]),"999.99"),"Atenção")
				ENDIF
				IF nYDPERCOF <> Val(Alltrim((_cAliasQry)->YDPERCOF))   
					MsgInfo("Per_COF difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][22]),"999.99"),"Atenção")
				ENDIF
				IF nPESO <> Val(Alltrim((_cAliasQry)->PESO))   
					MsgInfo("Peso difere com o da DeclaraÃ§Ã£o de Importação " + Transform(Val(aDadosLi[_nX][32]),"999.99"),"Atenção")
				ENDIF
				IF nYDPERII <> Val(Alltrim((_cAliasQry)->YDPERII))   
					MsgInfo("Per_II difere com o da Mercosul " + Transform(Val(aDadosLi[_nX][36]),"999.99"),"Atenção")
				ENDIF


				IF Empty(Alltrim(aDadosLi[_nX][4]))
					LOOP
				ENDIF

			Next
		
			(_cAliasQry)->(dbSkip())
		EndDo

Return()
