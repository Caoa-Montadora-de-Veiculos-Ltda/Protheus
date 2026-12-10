#Include "Protheus.CH"
#include "totvs.ch"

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

	Private nQtd     := 0 // GAP765 - Variavel que ira receber a quantidade da SD3, ou SD1
	Private cLocal   := ' '

	For nX := 1  To Len(aCols)
		cNumSer := ' '
		nRecSDB := aCols[nX][nPosRecno]
		nRecSDB := IIf(nRecSDB <= 0 , nRecSDB_01, nRecSDB)

		cNumSer := U_fVldNumSer(nRecSDB)
		cNumSer := PadR(cNumSer, GetSx3Cache('DB_NUMSERI', 'X3_TAMANHO') )

		If Empty(aCols[nX][nPosNumSer]) .and. !Empty(cNumSer)
			GdFieldPut( "DB_NUMSERI" , cNumSer , nX )
			GdFieldPut( "DB_QUANT"   , nQtd    , nX ) // GAP765 - Grava quantidade da SD3, ou SD1 no enderecamento
			GdFieldPut( "DB_LOCALIZ" , cLocal  , nX ) // GAP765 - Grava localização no enderecamento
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

	Do Case
		Case SDA->DA_ORIGEM == 'SD3'
			cCampo := 'D3_XCHASSI'
			cQuant := 'D3_QUANT'
		Case SDA->DA_ORIGEM == 'SD1'
			cCampo := 'D1_CHASSI'
			cQuant := 'D1_QUANT'
	EndCase

	cQuery := " SELECT SDA.DA_PRODUTO, SDA.DA_LOCAL, NNR.NNR_DESCRI, SDA.DA_DOC, SDA.DA_ORIGEM, SDA.DA_NUMSEQ "
	cQuery +=  CRLF + "   , "+AllTrim(cCampo)+" , "+AllTrim(cQuant)+" , "+AllTrim(SDA->DA_ORIGEM)+".*"
	cQuery +=  CRLF + "   FROM " + RetSqlName("SDA") + " SDA

	If SDA->DA_ORIGEM == 'SD3'
		cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("SD3") + " SD3
		cQuery +=  CRLF + "     ON SD3.D3_FILIAL   = SDA.DA_FILIAL
		cQuery +=  CRLF + "    AND SD3.D3_NUMSEQ   = SDA.DA_NUMSEQ
		cQuery +=  CRLF + "    AND SD3.D3_GRUPO    = 'VEIA' " // GAP765 - Validar apenas para Veiculos Acabados
		cQuery +=  CRLF + "    AND SD3.D_E_L_E_T_  = ' '
		cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("NNR") + " NNR " // GAP765 - Adicionada a tabela NNR para trazer a descrição do local de endereçamento
    	cQuery +=  CRLF + "     ON NNR.NNR_FILIAL = SDA.DA_FILIAL
    	cQuery +=  CRLF + "     AND NNR.NNR_CODIGO = SDA.DA_LOCAL
    	cQuery +=  CRLF + "     AND NNR.D_E_L_E_T_ = ' '
	EndIf

	If SDA->DA_ORIGEM == 'SD1'
		cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("SD1") + " SD1
		cQuery +=  CRLF + "     ON SD1.D1_FILIAL   = SDA.DA_FILIAL
		cQuery +=  CRLF + "    AND SD1.D1_NUMSEQ   = SDA.DA_NUMSEQ
		cQuery +=  CRLF + "    AND SD1.D_E_L_E_T_  = ' '
		cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("NNR") + " NNR " // GAP765 - Adicionada a tabela NNR para trazer a descrição do local de endereçamento
    	cQuery +=  CRLF + "     ON NNR.NNR_FILIAL = SDA.DA_FILIAL
    	cQuery +=  CRLF + "     AND NNR.NNR_CODIGO = SDA.DA_LOCAL
    	cQuery +=  CRLF + "     AND NNR.D_E_L_E_T_ = ' '
	EndIf

	If SDA->DA_ORIGEM == 'SD2'
		cQuery +=  CRLF + "   LEFT JOIN " + RetSqlName("SD2") + " SD2
		cQuery +=  CRLF + "     ON SD2.D2_FILIAL   = SDA.DA_FILIAL
		cQuery +=  CRLF + "    AND SD2.D2_NUMSEQ   = SDA.DA_NUMSEQ
		cQuery +=  CRLF + "    AND SD2.D_E_L_E_T_  = ' '
	EndIf

	cQuery +=  CRLF + "  WHERE SDA.R_E_C_N_O_  = '"+ cValToChar( SDA->(RECNO()) ) +"'"
	cQuery +=  CRLF + "    AND SDA.D_E_L_E_T_  = ' '

	cQuery	:= ChangeQuery(cQuery)
	DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cTmpx,.T.,.T.)

	DbSelectArea(cTmpx)
	If !(cTmpx)->(Eof())
		cRet   := (cTmpx)->&(cCampo)
		nQtd   := (cTmpx)->&(cQuant) // GAP765 - Variavel que ira receber a quantidade da SD3, ou SD1
		cLocal := (cTmpx)->NNR_DESCRI // GAP765 - Variavel que ira receber a descrição do local de endereçamento
	EndIf

	(cTmpx)->(DbCloseArea())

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
	Local cNumSer    := M->DB_NUMSERI
	
    cNumSer := U_fVldNumSer()
	cNumSer := PadR(cNumSer, GetSx3Cache('DB_NUMSERI', 'X3_TAMANHO') )

	If !Empty(M->DB_NUMSERI) .And. M->DB_NUMSERI <> cNumSer
		 MsgInfo("Chassi digitado '"+ AllTrim(M->DB_NUMSERI)+"', diverge do documento de origem '"+ AllTrim(cNumSer)+"'","CAOA - Valida Número de Série")
		lRet    := .F.
		GdFieldPut( "DB_NUMSERI", cNumSer , n )
	EndIf

	//If Empty(aCols[nX][GDFieldPos('DB_LOCALIZ' ,aHeader)]) 
	//	MsgInfo("Campo de endereçamento obrigatório a digitação","CAOA - Endereçamento")
	//	lRet    := .F.
	//EndIf

	RestArea(aArea)

Return cNumSer
