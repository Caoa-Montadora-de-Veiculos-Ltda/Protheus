#Include "TOTVS.CH"

/*/{Protheus.doc} A265COL
	         Ponto de entrada do ACOLS do grid da rotina MATA265
	@type    User Function
	@author  Cintia Araujo
	@since   05/02/2025
	@history Usado para gravar dados no campo DB_NUMSERI
	@return  lRet
/*/ 
 
User function A265COL() 

    Local lRet       := .T.
    Local nX         := 0
    Local nPosNumSer := GDFieldPos('DB_NUMSERI',aHeader)
    Local nPosRecno  := GDFieldPos('DB_REC_WT' ,aHeader)
    Local nRecSDB_01 := aCols[1][nPosRecno] 

    For nX := 1  To Len(aCols)
        cNumSer := ' '
        nRecSDB := aCols[nX][nPosRecno]
        nRecSDB := IIf(nRecSDB <= 0 , nRecSDB_01, nRecSDB)

        cNumSer := U_fVldNumSer(nRecSDB)
        cNumSer := PadR(cNumSer, GetSx3Cache('DB_NUMSERI', 'X3_TAMANHO') )

        If Empty(aCols[nX][nPosNumSer]) .and. !Empty(cNumSer)
            GdFieldPut( "DB_NUMSERI", cNumSer , nX )    
        EndIf 
    Next nX

Return lRet

/*/{Protheus.doc} fVldNumSer
	         Valida Chassi nas tabelas de movimentos
	@type    User Function
	@author  Cintia Araujo
	@since   05/02/2025
	@return  Numero de serie dos campos D3_XCHASSI, D1_CHASSI, D2_XCHASSI
/*/ 
User Function fVldNumSer(nRecSDB)
    
	Local cTmpx		:= GetNextAlias()
	Local cQuery	:= ""
	Local cRet		:= ""

	Default nRecSDB := 0 

    If nRecSDB <> 0
        SDB->(DbGoTo(nRecSDB))

        cCampo := Iif(SDA->DA_ORIGEM == 'SD3', 'D3_XCHASSI', Iif(SDA->DA_ORIGEM == 'SD1','D1_CHASSI', 'D2_NUMSERI' ))

        cQuery :=         " SELECT SDA.DA_PRODUTO, SDA.DA_LOCAL, SDA.DA_DOC, SDA.DA_ORIGEM, SDA.DA_NUMSEQ, SDA.DA_NUMSERI," 
        cQuery +=  CRLF + "        SDB.DB_PRODUTO, SDB.DB_LOCAL, SDB.DB_DOC, SDB.DB_ORIGEM, SDB.DB_NUMSEQ, SDB.DB_NUMSERI," 
        cQuery +=  CRLF + "        SDB.DB_TM, SDB.DB_TIPO, SDB.DB_IDOPERA, SDB.DB_SERVIC, SD3.D3_XCHASSI , "+AllTrim(SDA->DA_ORIGEM)+".*"
        cQuery +=  CRLF + "   FROM " + RetSqlName("SDA") + " SDA      

        cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("SDB") + " SDB "      
        cQuery +=  CRLF + "     ON SDB.R_E_C_N_O_  = '"+ cValToChar(nRecSDB) +"'"
        cQuery +=  CRLF + "    AND SDB.D_E_L_E_T_  = ' '

        If SDA->DA_ORIGEM == 'SD3'
            cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("SD3") + " SD3      
            cQuery +=  CRLF + "     ON SD3.D3_FILIAL   = SDB.DB_FILIAL
            cQuery +=  CRLF + "    AND SD3.D3_COD      = SDB.DB_PRODUTO
            cQuery +=  CRLF + "    AND SD3.D3_LOCAL    = SDB.DB_LOCAL
            cQuery +=  CRLF + "    AND SD3.D3_DOC      = SDB.DB_DOC
            cQuery +=  CRLF + "    AND SD3.D3_NUMSEQ   = SDB.DB_NUMSEQ
            cQuery +=  CRLF + "    AND SD3.D_E_L_E_T_  = ' '
        EndIf

        If SDA->DA_ORIGEM == 'SD1'
            cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("SD1") + " SD1
            cQuery +=  CRLF + "     ON SD1.D1_FILIAL   = SDB.DB_FILIAL
            cQuery +=  CRLF + "    AND SD1.D1_COD      = SDB.DB_PRODUTO
            cQuery +=  CRLF + "    AND SD1.D1_LOCAL    = SDB.DB_LOCAL
            cQuery +=  CRLF + "    AND SD1.D1_DOC      = SDB.DB_DOC
            cQuery +=  CRLF + "    AND SD1.D1_NUMSEQ   = SDB.DB_NUMSEQ
            cQuery +=  CRLF + "    AND SD1.D_E_L_E_T_  = ' '
        EndIf	

        If SDA->DA_ORIGEM == 'SD2'
            cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("SD2") + " SD2
            cQuery +=  CRLF + "     ON SD2.D2_FILIAL   = SDB.DB_FILIAL
            cQuery +=  CRLF + "    AND SD2.D2_COD      = SDB.DB_PRODUTO
            cQuery +=  CRLF + "    AND SD2.D2_LOCAL    = SDB.DB_LOCAL
            cQuery +=  CRLF + "    AND SD2.D2_DOC      = SDB.DB_DOC
            cQuery +=  CRLF + "    AND SD2.D2_NUMSEQ   = SDB.DB_NUMSEQ
            cQuery +=  CRLF + "    AND SD2.D_E_L_E_T_  = ' '
        EndIf	

        cQuery +=  CRLF + "  WHERE SDA.R_E_C_N_O_  = '"+ cValToChar( SDA->(RECNO()) ) +"'"
        cQuery +=  CRLF + "    AND SDA.D_E_L_E_T_  = ' '

        cQuery	:= ChangeQuery(cQuery)
        DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cTmpx,.T.,.T.)

        DbSelectArea(cTmpx)
        If !(cTmpx)->(Eof())
            cRet := (cTmpx)->&(cCampo)
        EndIf

        (cTmpx)->(DbCloseArea())
    EndIf

Return cRet

/*/{Protheus.doc} VldCPEmp
	         Validacao do campo DB_NUMSERI - Chamado em Gatilho 
	@type    User Function
	@author  Cintia Araujo
	@since   05/02/2025
	@return  lRet
/*/ 
User Function VldCPEmp() 

	Local aArea      := GetArea()
	Local lRet       := .T.
    Local nPosRecno  := GDFieldPos('DB_REC_WT' ,aHeader)
    Local cNumSer    := M->DB_NUMSERI
    Local nRecSDB    := aCols[n][nPosRecno]
    Local nRecSDB_01 := aCols[1][nPosRecno]
 
    nRecSDB := IIf(nRecSDB <= 0 , nRecSDB_01, nRecSDB)

    cNumSer := U_fVldNumSer(nRecSDB) 
    cNumSer := PadR(cNumSer, GetSx3Cache('DB_NUMSERI', 'X3_TAMANHO') )
 
	If !Empty(M->DB_NUMSERI) .And. M->DB_NUMSERI <> cNumSer
		If !FWAlertYesNo("Chassi digitado '"+ AllTrim(M->DB_NUMSERI)+"', deverge do Apontamento '"+ AllTrim(cNumSer)+"', deseja continuar ? ","CAOA - Valida Número de Série")
	    	lRet    := .F.
            cNumSer := CriaVar('DB_NUMSERI',.F.)
        Else
	    	lRet    := .F.
            cNumSer := M->DB_NUMSERI

            GdFieldPut( "DB_NUMSERI", cNumSer , n )    
    	EndIf
	EndIf

    RestArea(aArea)

Return cNumSer
