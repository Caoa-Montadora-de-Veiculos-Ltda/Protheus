#include "totvs.ch"
#include "TopConn.ch"

/* =====================================================================================
Programa.:              ZEICF017
Autor....:              CAOA - Valter Carvalho
Data.....:              15/11/2021
Descricao / Objetivo:   Insere a inf da cd5 para as notas filhas de container, e muda o tipo do documento para "C" 
                        para poder ser transmitido
Doc. Origem:            
Solicitante:            CAOA - Montadora - Anápolis
Uso......:              mt103fimn   202001200100000000000107               
===================================================================================== */

User Function ZEICF017()

     Local cAliTmp := GetNextAlias()
     Local cQuery  := ""
     Local aAreaD1 := SD1->(GetArea())
     
     DbSelectArea("SD1")
     SD1->(DbSetOrder(1))

     DbSelectArea("CD5") // CD5_FILIAL+CD5_DOC+CD5_SERIE+CD5_FORNEC+CD5_LOJA+CD5_ITEM
     CD5->(DbSetOrder(4))

     If !SD1->(MsSeek(SF1->(F1_FILIAL + F1_DOC + F1_SERIE + F1_FORNECE + F1_LOJA)))
          RestArea(aAreaD1)
          Return
     EndIf

     cQuery += CRLF + " SELECT DISTINCT  "
     cQuery += CRLF + "      SW2.W2_PO_NUM "
     cQuery += CRLF + "    , SW2.W2_TIPO_EM "
     cQuery += CRLF + "    , SW6.W6_DI_NUM "
     cQuery += CRLF + "    , SW6.W6_DTREG_D "
     cQuery += CRLF + "    , SW6.W6_DT_DESE "
     cQuery += CRLF + "    , SW6.W6_LOCAL "
     cQuery += CRLF + "    , SW6.W6_LOCALN "
     cQuery += CRLF + "    , SF1.F1_COND "
     cQuery += CRLF + "    , SF1.F1_SERIE "
     cQuery += CRLF + "    , SF1.F1_DOC "
     cQuery += CRLF + "    , SZM.ZM_INVOICE "
     cQuery += CRLF + "    , SW8.W8_INVOICE "
     cQuery += CRLF + "    , SZM.ZM_CONT "
     cQuery += CRLF + "    , SW8.W8_HAWB "
     cQuery += CRLF + "    , SW6.W6_UFDESEM "
     cQuery += CRLF + " FROM " + RetSqlName("SW8") + " SW8 "
     cQuery += CRLF + "    LEFT JOIN " + RetSqlName("SW6") + " SW6 "
     cQuery += CRLF + "       ON  SW6.D_E_L_E_T_ = ' ' " 
     cQuery += CRLF + "       AND SW6.W6_FILIAL  = SW8.W8_FILIAL " 
     cQuery += CRLF + "       AND SW6.W6_HAWB    = SW8.W8_HAWB "
     cQuery += CRLF + "    LEFT JOIN " + RetSqlName("SW2") + " SW2 "
     cQuery += CRLF + "       ON  SW2.D_E_L_E_T_ = ' '  " 
     cQuery += CRLF + "       AND SW6.W6_FILIAL = SW2.W2_FILIAL  " 
     cQuery += CRLF + "       AND SW6.W6_PO_NUM = SW2.W2_PO_NUM "
     cQuery += CRLF + "    LEFT JOIN " + RetSqlName("SF1") + " SF1  " 
     cQuery += CRLF + "       ON  SF1.D_E_L_E_T_ = ' '  " 
     cQuery += CRLF + "       AND SF1.F1_FILIAL = SW8.W8_FILIAL  " 
     cQuery += CRLF + "       AND SF1.F1_FORNECE = SW8.W8_FORN  " 
     cQuery += CRLF + "       AND SF1.F1_LOJA = SW8.W8_FORLOJ  " 
     cQuery += CRLF + "       AND SF1.F1_HAWB = SW8.W8_HAWB "
     cQuery += CRLF + "    LEFT JOIN " + RetSqlName("SZM") + " SZM  " 
     cQuery += CRLF + "       ON  SZM.D_E_L_E_T_ = ' '  " 
     cQuery += CRLF + "       AND SZM.ZM_FILIAL = SW8.W8_FILIAL "
     cQuery += CRLF + "       AND SZM.ZM_INVOICE = SW8.W8_INVOICE  "
     cQuery += CRLF + " WHERE  "
     cQuery += CRLF + "        SW8.D_E_L_E_T_ = ' '  "
     cQuery += CRLF + "    AND SW8.W8_FILIAL = '" + xFilial("SW8") + "' "
     cQuery += CRLF + "    AND SW8.W8_HAWB   = '" + SD1->D1_XCONHEC + "' "
     cQuery := ChangeQuery(cQuery)

     MPSysOpenQuery(cQuery, cAliTmp)

     If (cAliTmp)->(Eof())
          (cAliTmp)->(DbCloseArea())
          RestArea(aAreaD1)
          Return
     EndIf

     While SD1->(!Eof()) .AND. ;
          (SF1->(F1_FILIAL + F1_DOC + F1_SERIE + F1_FORNECE + F1_LOJA) == SD1->(D1_FILIAL + D1_DOC + D1_SERIE + D1_FORNECE + D1_LOJA)) 


          If CD5->(MsSeek(SF1->(F1_FILIAL + F1_DOC + F1_SERIE + F1_FORNECE + F1_LOJA) + SD1->D1_ITEM)) == .T.
		     RecLock("CD5", .F.)
		     CD5->(DbDelete())
		     CD5->(MsUnLock())
	     EndIf		                    

		RecLock("CD5", .T.)
          CD5->CD5_FILIAL := SF1->F1_FILIAL
          CD5->CD5_DOC    := SF1->F1_DOC
          CD5->CD5_SERIE  := SF1->F1_SERIE
          CD5->CD5_FORNEC := SF1->F1_FORNECE
          CD5->CD5_LOJA   := SF1->F1_LOJA
          CD5->CD5_ITEM   := SD1->D1_ITEM
          CD5->CD5_ESPEC  := SF1->F1_ESPECIE
          CD5->CD5_LOCDES := (cAliTmp)->W6_LOCALN
          CD5->CD5_INTERM := "1"   
          CD5->CD5_CODEXP := SF1->F1_FORNECE
          CD5->CD5_NADIC  := "1" 
          CD5->CD5_SQADIC := "1" 
          CD5->CD5_NDI    := (cAliTmp)->W6_DI_NUM
          CD5->CD5_UFDES  := (cAliTmp)->W6_UFDESEM
          CD5->CD5_DTDI   := STOD((cAliTmp)->W6_DTREG_D)
          CD5->CD5_DTDES  := STOD((cAliTmp)->W6_DT_DESE)
          CD5->CD5_CODFAB := SF1->F1_FORNECE
          CD5->CD5_VTRANS := IIF( (cAliTmp)->W2_TIPO_EM = "M", "1", "2")          
          CD5->(MsUnLock())

          SD1->(DbSkip())
     End
 
     (cAliTmp)->(DBCloseArea())
     
     SD1->(RestArea(aAreaD1))
Return
