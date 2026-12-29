
#INCLUDE "Totvs.ch"
#INCLUDE "Protheus.ch"
#INCLUDE "Topconn.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 06/10/2025
Descricao: FUNCAO RASTREIO CARTDA DE CREDITO (EICLC100)
*/

#DEFINE _ENTER CHR(13)+CHR(10)

User Function EIC08I()
    
    //MsAdvSize() - 1 -> Linha inicial Ã¡rea trabalho.       | _aSize[1] = 0
    //MsAdvSize() - 2 -> Coluna inicial Ã¡rea trabalho.      | _aSize[2] = 30
    //MsAdvSize() - 3 -> Linha final Ã¡rea trabalho.         | _aSize[3] = 953
    //MsAdvSize() - 4 -> Coluna final Ã¡rea trabalho.        | _aSize[4] = 450
    //MsAdvSize() - 5 -> Coluna final dialog (janela).      | _aSize[5] = 1906
    //MsAdvSize() - 6 -> Linha final dialog (janela).       | _aSize[6] = 900
    //MsAdvSize() - 7 -> Linha inicial dialog (janela).     | _aSize[7] = 0
    //Local _aSize    := MsAdvSize(.T.)
    //Local nAltura   := _aSize[6]
    //Local nLargura  := _aSize[5]
    //Local nTamV     := _aSize[4]
    //Local nTamH     := _aSize[3]

    Local nI := 1 

    //Fontes
    Private    cFontUti   := "Tahoma"
    Private    oFontSub   := TFont():New(cFontUti,,-20)

    //Objetos
    Private oDlg
	Private oVar01
	Private oVar02
	Private oVar03

	//Varivaeis
	Private cNmuLC 	:= SWC->WC_LC_NUM
	Private dVencLC := SWC->WC_DT_VEN
	Private cNovaLC := Space(TamSX3("WC_LC_NUM")[1])
	Private dDTVenc := Date()

    //listas
    Private aSW9    := {}
    Private aSW8    := {}
    Private aSWB    := {}
    Private cSW9    := ""
    Private cSW8    := ""
    Private cSW8V2  := ""
    Private cSWB    := ""

    fGetDados() //RETORNA TODOS OS DADOS DA CARTA DE CREDITO

    For nI := 1 to len(aSW9)
        cSW9 := aSW9[nI][1]
        cSW9 += " / Nº da Invoice: " + aSW9[nI][2]
        cSW9 += " / " + aSW9[nI][3] + Alltrim(Transform(aSW9[nI][4],"@E 999,999,999.99"))
    Next nI

    For nI := 1 to len(aSW8)
        cSW8 += aSW8[nI][1] + " / "
    Next nI

    For nI := 1 to len(aSW8)
        cSW8V2 += aSW8[nI][2] + " / "
    Next nI

    For nI := 1 to len(aSWB)
        cSWB += aSWB[nI][1] + " / "
    Next nI

    DEFINE MSDIALOG oDlg FROM 05,10 TO 520,470 TITLE "Caoa - Rastreio da Carta de Credito" PIXEL

        @ 010,020 TO 060,210 LABEL " Processo EIC " OF oDlg PIXEL
        @ 020,025 GET OMEMO VAR cSW9 MEMO           SIZE 180,035 PIXEL OF oDlg WHEN .F.
        
        @ 070,020 TO 120,210 LABEL " Proformas Invoices " OF oDlg PIXEL
        @ 080,025 GET OMEMO VAR cSW8 MEMO           SIZE 180,035 PIXEL OF oDlg WHEN .F.

        @ 130,020 TO 180,210 LABEL " Solicitações de Importações " OF oDlg PIXEL
        @ 140,025 GET OMEMO VAR cSW8V2 MEMO           SIZE 180,035 PIXEL OF oDlg WHEN .F.

        @ 190,020 TO 240,210 LABEL " Titulos das invoices associados " OF oDlg PIXEL
        @ 200,025 GET OMEMO VAR cSWB MEMO           SIZE 180,035 PIXEL OF oDlg WHEN .F.

        DEFINE SBUTTON FROM 245,185 TYPE 1 ACTION ( oDlg:End()) ENABLE OF oDlg
    
    ACTIVATE MSDIALOG oDlg CENTER

Return

Static Function fGetDados()
   
    Local cQuery := ""
    Local cAlias := GetNextAlias()
	Local lFrtSeg := .F.
    Local nValSW9 := 0
    Local nVMoeda1 := 0
    Local nVMoeda2 := 0


    //W9_MOE_FOB = YE_MOEDA (ULTIMA DT) | YE_VLFISCA  / 

    //W9_INCOTER = YJ_COD

    //SW9.W9_FOB_TOT
    //SW9.W9_SEGURO
    //SW9.W9_FRETEIN

    //divide o antigo pelo atual * 100 = porcentagem do valor na epoca
    //valor da moeda atual * porcentagem acima / 100
    //o valor acima somar com o valor da carta


    /* ----------------------------------- PROCESSO EIC | SW9 ----------------------------------- */
    cQuery := " SELECT "
    cQuery += " SW9.W9_FILIAL   AS W9_FILIAL, "
    cQuery += " SW9.W9_INCOTER  AS W9_INCOTER, "
    cQuery += " SW9.W9_HAWB     AS W9_HAWB, "
    cQuery += " SW9.W9_INVOICE  AS W9_INVOICE,  "
    cQuery += " SW9.W9_MOE_FOB  AS W9_MOE_FOB, "
    cQuery += " SW2.W2_MOEDA    AS W2_MOEDA, "
    cQuery += " SW9.W9_FOB_TOT  AS W9_FOB_TOT, "
    cQuery += " SW9.W9_SEGURO   AS W9_SEGURO, "
    cQuery += " SW9.W9_FRETEIN  AS W9_FRETEIN "
	cQuery += " FROM " + RetSqlName("SWC") + " SWC "
    cQuery += " LEFT JOIN " + RetSqlName("SYH") + " SYH  ON SYH.YH_FILIAL = SWC.WC_FILIAL AND SYH.YH_LC_NUM = SWC.WC_LC_NUM "
    cQuery += " LEFT JOIN " + RetSqlName("SW2") + " SW2  ON SW2.W2_FILIAL = SYH.YH_FILIAL AND SW2.W2_PO_NUM = SYH.YH_PO_GI "
    cQuery += " LEFT JOIN " + RetSqlName("SW9") + " SW9  ON SW9.W9_FILIAL = SW2.W2_FILIAL AND SW9.W9_INVOICE = SW2.W2_PO_NUM "
	cQuery += " WHERE 1=1 "
	cQuery += " AND SWC.D_E_L_E_T_ = ' ' "
    cQuery += " AND SWC.WC_FILIAL = '"+SWC->WC_FILIAL+"' "
	cQuery += " AND SWC.WC_LC_NUM = '"+SWC->WC_LC_NUM+"' "

    TCQUERY cQuery NEW ALIAS (cAlias)

	IF (cAlias)->(!Eof())
		
        aSW9 := {}

		While (cAlias)->(!Eof())

            DBSelectArea("SYJ")
            dbsetorder(1)
            dbseek((cAlias)->W9_FILIAL + (cAlias)->W9_INCOTER)

            IF SYJ->(!EoF())
                IF SYJ->YJ_CLFRETE = 1 .AND. YJ_CLSEGUR = 1
                    lFrtSeg := .T.
                ENDIF
            ENDIF
                        
            SYJ->(DbCloseArea())
            
            //SE A MOEDA DA INVOICE FOR DIFERENTE DA MOEDA DO PO DEVERA FAZER A CONVERCAO.
            IF (cAlias)->W9_MOE_FOB <> (cAlias)->W2_MOEDA

                DBSelectArea("SYE")
                dbsetorder(2)
                dbseek((cAlias)->W9_FILIAL + (cAlias)->W9_MOE_FOB)

                IF SYE->(!EoF())
                    SYE->(DbGobottom()) //PEGA A ULTIMA DATA DA MOEDA FILTRADA - INVOICE.
                    nVMoeda1 := 0
                    nVMoeda1 := SYE->YE_VLFISCA
                ENDIF

                SYE->(DbCloseArea())

                DBSelectArea("SYE")
                dbsetorder(2)
                dbseek((cAlias)->W9_FILIAL + (cAlias)->W2_MOEDA)

                IF SYE->(!EoF())
                    SYE->(DbGobottom()) //PEGA A ULTIMA DATA DA MOEDA FILTRADA - PO.
                    nVMoeda2 := 0
                    nVMoeda2 := SYE->YE_VLFISCA
                ENDIF

                SYE->(DbCloseArea())

            ENDIF

            nValSW9 := 0

            //SE VERDADEIRO SOMAR OS CAMPOS W9_SEGURO E W9_FRETEIN NO VALOR W9_FOB_TOT
            IF lFrtSeg = .T.

                nValSW9 := (cAlias)->W9_FOB_TOT + (cAlias)->W9_SEGURO + (cAlias)->W9_FRETEIN

                IF nVMoeda1 > 0 .AND. nVMoeda2 > 0
                    nValSW9 := nValSW9 * (nVMoeda1 / nVMoeda2)
                ENDIF

            ELSE

                nValSW9 := (cAlias)->W9_FOB_TOT

                IF nVMoeda1 > 0 .AND. nVMoeda2 > 0
                    nValSW9 := nValSW9 * (nVMoeda1 / nVMoeda2)
                ENDIF

            ENDIF

            aAdd(aSW9,{Alltrim((cAlias)->W9_HAWB),Alltrim((cAlias)->W9_INVOICE),(cAlias)->W9_MOE_FOB,nValSW9})

			(cAlias)->(dBskip())

		EndDo
    
    ELSE
        
        aSW9 := {}
        aAdd(aSW9,{"","",0})

	ENDIF

	(cAlias)->(DbCloseArea())


    /* ----------------------------------- PROFORMA INVOICE/SOLICITACAO DE IMPORTACAO | SW8 ----------------------------------- */
    cQuery := " SELECT "
    cQuery += " SW8.W8_PO_NUM     AS W8_PO_NUM, "
    cQuery += " SW8.W8_SI_NUM     AS W8_SI_NUM "
	cQuery += " FROM " + RetSqlName("SWC") + " SWC "
    cQuery += " LEFT JOIN " + RetSqlName("SYH") + " SYH  ON SYH.YH_FILIAL = SWC.WC_FILIAL AND SYH.YH_LC_NUM = SWC.WC_LC_NUM "
    cQuery += " LEFT JOIN " + RetSqlName("SW2") + " SW2  ON SW2.W2_FILIAL = SYH.YH_FILIAL AND SW2.W2_PO_NUM = SYH.YH_PO_GI "
    cQuery += " LEFT JOIN " + RetSqlName("SW8") + " SW8  ON SW8.W8_FILIAL = SW2.W2_FILIAL AND SW8.W8_INVOICE = SW2.W2_PO_NUM "
	cQuery += " WHERE 1=1 "
	cQuery += " AND SWC.D_E_L_E_T_ = ' ' "
    cQuery += " AND SWC.WC_FILIAL = '"+SWC->WC_FILIAL+"' "
	cQuery += " AND SWC.WC_LC_NUM = '"+SWC->WC_LC_NUM+"' "

    TCQUERY cQuery NEW ALIAS (cAlias)

	IF (cAlias)->(!Eof())
		
        aSW8 := {}

		While (cAlias)->(!Eof())

            aAdd(aSW8,{Alltrim((cAlias)->W8_PO_NUM),Alltrim((cAlias)->W8_SI_NUM)})

			(cAlias)->(dBskip())

		EndDo

    ELSE 

        aSW8 := {}
        aAdd(aSW8,{"",""})

	ENDIF

	(cAlias)->(DbCloseArea())


    /* ----------------------------------- Titulos da invoice | SWB ----------------------------------- */
    cQuery := " SELECT "
    cQuery += " SWB.WB_NUMDUP   AS WB_NUMDUP, "
    cQuery += " SWB.WB_PARCELA  AS WB_PARCELA  "
	cQuery += " FROM " + RetSqlName("SWC") + " SWC "
    cQuery += " LEFT JOIN " + RetSqlName("SYH") + " SYH  ON SYH.YH_FILIAL = SWC.WC_FILIAL AND SYH.YH_LC_NUM = SWC.WC_LC_NUM "
    cQuery += " LEFT JOIN " + RetSqlName("SW2") + " SW2  ON SW2.W2_FILIAL = SYH.YH_FILIAL AND SW2.W2_PO_NUM = SYH.YH_PO_GI "
    cQuery += " LEFT JOIN " + RetSqlName("SWB") + " SWB  ON SWB.WB_FILIAL = SW2.W2_FILIAL AND SWB.WB_INVOICE = SW2.W2_PO_NUM "
	cQuery += " WHERE 1=1 "
	cQuery += " AND SWC.D_E_L_E_T_ = ' ' "
    cQuery += " AND SWC.WC_FILIAL = '"+SWC->WC_FILIAL+"' "
	cQuery += " AND SWC.WC_LC_NUM = '"+SWC->WC_LC_NUM+"' "

    TCQUERY cQuery NEW ALIAS (cAlias)

	IF (cAlias)->(!Eof())
		
        aSWB := {}

		While (cAlias)->(!Eof())

            aAdd(aSWB,{Alltrim((cAlias)->WB_NUMDUP) + " " + Alltrim((cAlias)->WB_PARCELA)})

			(cAlias)->(dBskip())

		EndDo

    ELSE

        aSWB := {}
        Add(aSWB,{""})


	ENDIF

	(cAlias)->(DbCloseArea())

Return
