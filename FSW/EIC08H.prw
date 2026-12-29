
#INCLUDE "Totvs.ch"
#INCLUDE "Protheus.ch"
#INCLUDE "Topconn.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 06/10/2025
Descricao: FUNCAO RENOVACAO DA CARTDA DE CREDITO (EICLC100)
*/

#DEFINE _ENTER CHR(13)+CHR(10)

//Funcao para Renovar a Carta de Credito
User Function EIC08H()

    //MsAdvSize() - 1 -> Linha inicial Ã¡rea trabalho.       | _aSize[1] = 0
    //MsAdvSize() - 2 -> Coluna inicial Ã¡rea trabalho.      | _aSize[2] = 30
    //MsAdvSize() - 3 -> Linha final Ã¡rea trabalho.         | _aSize[3] = 953
    //MsAdvSize() - 4 -> Coluna final Ã¡rea trabalho.        | _aSize[4] = 450
    //MsAdvSize() - 5 -> Coluna final dialog (janela).      | _aSize[5] = 1906
    //MsAdvSize() - 6 -> Linha final dialog (janela).       | _aSize[6] = 900
    //MsAdvSize() - 7 -> Linha inicial dialog (janela).     | _aSize[7] = 0
    //Local _aSize := MsAdvSize(.T.)
    //Local nAltura := _aSize[6]
    //Local nLargura := _aSize[5]
    //Local nTamV := _aSize[4]
    //Local nTamH := _aSize[3] 
	
    //Fontes
    Private    cFontUti   := "Tahoma"
    Private    oFontSub   := TFont():New(cFontUti,,-20)

    //Objetos
    Private oDlgRnvRnv
	Private oVar01
	Private oVar02
	Private oVar03

	//Varivaeis
	Private cNmuLC 	:= SWC->WC_LC_NUM
	Private dVencLC := SWC->WC_DT_VEN
	Private cNovaLC := Space(TamSX3("WC_LC_NUM")[1])
	Private dDTVenc := Date()

	IF fValidTit() //VALIDA SE A CARTA ORIGEM POSSUI TITULO GERADO.

		DEFINE MSDIALOG oDlgRnv FROM 05,10 TO 170,470 TITLE "Caoa - Renovar Carta de Credito" PIXEL

			@ 010,020 TO 060,110 LABEL " LC Atual " OF oDlgRnv PIXEL

			@ 025, 025 SAY oTit01 PROMPT "Num LC: "                  	SIZE 070, 020 OF oDlgRnv PIXEL
			@ 020, 050 MSGET oVar01 VAR cNmuLC                          SIZE 050, 011 PIXEL OF oDlgRnv WHEN .F. Picture "@!"
			@ 043, 025 SAY oTit02 PROMPT "Dt Venc: "						SIZE 070, 020 OF oDlgRnv PIXEL
			@ 040, 050 MSGET oVar02 VAR dVencLC                         SIZE 050, 011 PIXEL OF oDlgRnv WHEN .F. Picture "@D"

			@ 010,120 TO 060,210 LABEL " Nova LC " OF oDlgRnv PIXEL

			@ 025, 125 SAY oTit03 PROMPT "Num LC: "                  	SIZE 070, 020 OF oDlgRnv PIXEL
			@ 020, 150 MSGET oVar03 VAR cNovaLC                         SIZE 050, 011 PIXEL OF oDlgRnv WHEN .T. Picture "@!"
			@ 043, 125 SAY oTit03 PROMPT "Dt Venc: "						SIZE 070, 020 OF oDlgRnv PIXEL
			@ 040, 150 MSGET oVar04 VAR dDTVenc                         SIZE 050, 011 PIXEL OF oDlgRnv WHEN .T. Picture "@D"

		
			//TButton():New( 027, 225 , "Filtro"		   	,oDlgRnvRnv,{|| fFiltro() }, 	050,011, ,,,.T.,,,,,,)
			DEFINE SBUTTON FROM 065,155 TYPE 2 ACTION ( oDlgRnv:End()) ENABLE OF oDlgRnv
			DEFINE SBUTTON FROM 065,185 TYPE 1 ACTION ( fRenova() ) ENABLE OF oDlgRnv

		ACTIVATE MSDIALOG oDlgRnv CENTER
	
	ENDIF

Return

Static Function fValidTit()

	Local lRet := .T.
	Local cQuery := ""
	Local cAlias := GetNextAlias()

	cQuery := " SELECT SE2.R_E_C_N_O_ AS RECNOSE2 "
	cQuery += " FROM " + RetSqlName("SE2") + " SE2 "
	cQuery += " WHERE 1=1 " 
	cQuery += " AND SE2.D_E_L_E_T_ 	= ' ' " 
	cQuery += " AND SE2.E2_TIPO 	= 'PR ' "
	cQuery += " AND SE2.E2_FILIAL 	= '" + SUBSTR(SWC->WC_FILIAL,1,4) + "' "
	cQuery += " AND SE2.E2_FILORIG 	= '" + SWC->WC_FILIAL + "' "
	cQuery += " AND SE2.E2_XLC 		= '" + SWC->WC_LC_NUM + "' "
	
	TCQUERY cQuery NEW ALIAS (cAlias)

	If (cAlias)->(!Eof())

		MsgInfo("Carta de Credito possui Titulo gerado. N�o poder� ser renovada.", "Caoa - Renovar Carta de Credito.")
		lRet := .F.

	Endif

Return lRet

Static Function fRenova()

	Local cQuery := ""
	Local cAlias := GetNextAlias()

	Local cFilSWC	 := SWC->WC_FILIAL
	Local cNumSWC 	 := cNovaLC
	Local cEmiSWC 	 := Date()
	Local cVencSWC 	 := dDTVenc
	Local cProrogSWC := SWC->WC_PRORROG
	Local cEmbSWC  	 := SWC->WC_DT_EMB
	Local cNegocSWC  := SWC->WC_DT_NEG
	Local cTransbSWC := SWC->WC_TRANSB
	Local cEmbParSWC := SWC->WC_EMB_PAR
	Local cBancoSWC  := SWC->WC_BANCO
	Local cAgencSWC  := SWC->WC_AGENCIA
	Local cPervSWC	 := SWC->WC_PERVAL
	//Local cSaldoSWC  := SWC->WC_PER_FOB
	//Local cValPedSWC := SWC->WC_VLR_ABE
	Local cValLCSWC  := SWC->WC_VLRCART
	Local cDespSWC	 := SWC->WC_DESPEMB
	Local cLCOrigSWC := SWC->WC_LC_NUM

	IF EMPTY(Alltrim(cNovaLC))
		MsgAlert("Numero LC em branco.","Caoa - Renovar Carta de Credito.")
		Return
	Endif

	IF eMPTY(Alltrim(DTOS(dDTVenc)))
		MsgAlert("Data Vencimento em branco.","Caoa - Renovar Carta de Credito.")
		Return
	Endif


	/* -------------------------- GRAVA NOVA CARTA DE CREDITO -------------------------- */
	RecLock("SWC", .T.)
		SWC->WC_FILIAL	:= cFilSWC	 
		SWC->WC_LC_NUM	:= cNumSWC 	 
		SWC->WC_DT_EMI	:= cEmiSWC 	 
		SWC->WC_DT_VEN	:= cVencSWC 	 
		SWC->WC_PRORROG	:= cProrogSWC 
		SWC->WC_DT_EMB	:= cEmbSWC  	 
		SWC->WC_DT_NEG	:= cNegocSWC  
		SWC->WC_TRANSB	:= cTransbSWC 
		SWC->WC_EMB_PAR	:= cEmbParSWC 
		SWC->WC_BANCO	:= cBancoSWC  
		SWC->WC_AGENCIA	:= cAgencSWC  
		SWC->WC_PERVAL	:= cPervSWC	 
		SWC->WC_PER_FOB	:= cValLCSWC 	//cSaldoSWC  - UTILIZAR O MESMO VALOR DA ABERTURA DA CARTA
		SWC->WC_VLR_ABE	:= 0 			//cValPedSWC - ZERAR OS VALORES DE PEDIDOS (LC NOVA NAO POSSUI PO'S)
		SWC->WC_VLRCART	:= cValLCSWC  
		SWC->WC_DESPEMB	:= cDespSWC	 
		SWC->WC_XLCORIG	:= cLCOrigSWC 
	SWC->(MsUnlock())


	/* -------------------------- REMOVE PO'S DA CARTA DE CREDITO ANTIGA -------------------------- */
	cQuery := " SELECT "
	cQuery += " SYH.R_E_C_N_O_  AS RECNOSYH "
	cQuery += " FROM " + RetSqlName("SYH") + " SYH "
	cQuery += " WHERE 1=1 "
	cQuery += " AND SYH.D_E_L_E_T_ = ' ' "
	cQuery += " AND SYH.YH_LC_NUM = '"+cLCOrigSWC+"' "

	TCQUERY cQuery NEW ALIAS (cAlias)

	IF (cAlias)->(!Eof())
		
		While (cAlias)->(!Eof())

			DBSelectArea("SYH")
			SYH->(DBGoto((cAlias)->RECNOSYH))

			SYH->(RecLock("SYH",.F.))
				//SYH->YH_LC_NUM := cNovaLC
				SYH->(dbDelete())
			SYH->(MsUnlock())

			SYH->(DbCloseArea())

			(cAlias)->(dBskip())

		EndDo

	ENDIF

	(cAlias)->(DbCloseArea())

	/* -------------------------- ZERA VALORES DE PEDIDOS DA CARTA ANTIGA -------------------------- */
	DBSelectArea("SWC")
    dbsetorder(1)
    dbseek(cFilSWC+cLCOrigSWC)

	IF SWC->(!EoF())
		
		SWC->(RecLock("SYH",.F.))
			SWC->WC_VLR_ABE := 0
			SWC->WC_PER_FOB	:= SWC->WC_VLRCART
		SWC->(MsUnlock())

	Endif

	SWC->(DbCloseArea())
	
	MsgInfo("Carta de Creito Renovada com Sucesso.", "Caoa - Renovar Carta de Credito.")
	oDlgRnv:End()

Return
