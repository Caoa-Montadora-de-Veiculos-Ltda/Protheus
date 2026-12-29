#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"

//-------------------------------------------------------------------
/*/{Protheus.doc} JFltF3SED 
FILTRO DA CONSULTA PADRAO 'SED'
PARAMETRO DO PADRAO @#JFltF3SED()
PARAMETRO DO CUSTOMIZADO @#U_ZFINCSED() 
Filtro da consulta padrão "SED".
Utilizado para localização "BRA".

@param lFiltroSQL, .T. Indica que o filtro é no formato SQL
                   .F. Indica que o filtro é no formato ADVPL

@return cRet   Filtro usado na consulta

@author Jorge Martins - LINHA 23 A 54 ROTINA PADRAO DO PROTHEUS
@author Roberto Marques Linha 57 a 62 ROTINA CUSTOMIZADA PADRAO CAOA
@since  04/09/2024
/*/
//-------------------------------------------------------------------
User Function ZFINCSED(lFiltroSQL)
    Local cRet     := ""
    Local lIntPFS  := SuperGetMV("MV_JURXFIN",, .F.) // Integração SIGAPFS x SIGAFIN
    Local cCampo   := Alltrim(StrTran(ReadVar(), 'M->', ''))
    Local cRetNat  := ""
    Default lFiltroSQL := .F.

	// Filtro padrão da consulta
	cRet := IIf(lFiltroSQL, "@ED_TIPO IN (' ', '2')", ;
	                        "@#SED->ED_TIPO $ ' /2'@#")

	// A consulta terá seu filtro alterado somente para campos indicados abaixo.
	// Pois existem vários campos que utilizam a consulta, porém não necessitam de alteração.
	If lIntPFS
		If cCampo == "E7_NATUREZ"
			cRet := IIf(lFiltroSQL, "@ED_TIPO = '2' AND ED_CMOEJUR <> ' ' AND ED_MSBLQL <> '1' AND ED_CCJURI NOT IN ('5','6')", ;
			                        "@#SED->ED_TIPO == '2' .And. !Empty(SED->ED_CMOEJUR) .And. SED->ED_MSBLQL != '1' .And. !(SED->ED_CCJURI $ '5|6')@#")
		ElseIf (FwIsInCallStack("fA290Aut") .And. cCampo == "CNAT") .Or. ; // F3 do campo da tela de filtro na rotina de Faturas a Pagar/Aglutinação FINA290
		       (cCampo $ "E2_NATUREZ" .And. Type("ALTERA") == "L" .And. ALTERA .And. !Empty(SE2->E2_FATURA) .And. SE2->E2_ORIGEM $ "FINA290 |FINA290M") // F3 do campo E2_NATUREZ do Contas a Pagar, filtra natureza transitória na alteração de títulos a pagar aglutinados
			cRet := IIf(lFiltroSQL, "@ED_CCJURI = '7'", ;
			                        "@#SED->ED_CCJURI == '7'@#")
		EndIf
	EndIf

	If cCampo == "NRN_NATSLD"
		cRet := IIf(lFiltroSQL, "@ED_MSBLQL <> '1'", ;
		                        "@#SED->ED_MSBLQL != '1'@#")
	EndIf

	If cCampo == "NXG_CNATPG" .Or. cCampo == "NXP_CNATPG"
		cRet := IIf(lFiltroSQL, "@ED_TIPO = '2' AND ED_MSBLQL <> '1' AND ED_CRJUR = '1'", ;
		                        "@#SED->ED_TIPO == '2' .and. SED->ED_MSBLQL != '1' .And. SED->ED_CRJUR == '1' @#")
	EndIf

    //customizado padrao caoa realizar filtro Fornecedor x Natureza (ZE1)
    if(FWIsInCallStack("MATA103")) // exutar na nota fiscal de entrada
        If(!Empty(CA100FOR) .AND. !Empty(CLOJA))
            cRetNat := ZForNat(CA100FOR,CLOJA)
            cRet := substr(cRet,1,len(cRet)-2)
            cRet += " .AND. SED->ED_CODIGO $ '" + cRetNat + "'@#"
        Endif
    Elseif(FWIsInCallStack("FINA050") .OR. FWIsInCallStack("FINA750"))
        If(!Empty(M->E2_FORNECE) .AND. !Empty(M->E2_LOJA))
            cRetNat := ZForNat(M->E2_FORNECE,M->E2_LOJA)            
            cRet := substr(cRet,1,len(cRet)-2)
            cRet += " .AND. SED->ED_CODIGO $ '" + cRetNat + "'@#"
        Endif
    Endif
    

Return cRet

/*
Retorna Naturezas de Fornecedor x Natureza 
Natureza disponivel para fornecedor correspondente 
Roberto Marques
*/
Static Function ZForNat(cCodFor,cLoja)
    Local mSQL := ""
    Local cAliasTrb := GetNextAlias()
    Local aRet := {}

    mSQL := "SELECT ZE1_NATURE "
    mSQL += "FROM "+ RetSqlName("ZE1") + " ZE1 "
    mSQL += " WHERE ZE1_FORNEC='"+ cCodFor + "' AND ZE1_LOJFOR='"+cLoja+"' "
    mSQL += " AND ZE1.D_E_L_E_T_ = ' ' AND ZE1_FILIAL='"+xFilial("ZE1")+"'"
    mSQL := ChangeQuery(mSQL)

    dbUseArea(.T.,"TOPCONN",TcGenQry(,,mSQL),cAliasTrb,.T.,.F.)
	DbSelectArea(cAliasTrb)
	(cAliasTrb)->(dbGoTop())
    
    While (cAliasTrb)->(!Eof())
        Aadd(aRet,(cAliasTrb)->ZE1_NATURE)
        (cAliasTrb)->(dbSkip())
    Enddo
    
    (cAliasTrb)->(dbCloseArea())


    cRet := Arr2Str(aRet, "|")

Return cRet

Static Function Arr2Str(aMatriz, cChar, lPulaLn)

    Local cRet		:= ""
    Local nFor		:= 1

    Default aMatriz := {}
    Default cChar	:= ";"
    Default lPulaLn	:= .F.

    For nFor := 1 To Len(aMatriz)
        If nFor == Len(aMatriz)
            cRet += aMatriz[nFor]
        Else
            cRet += aMatriz[nFor]+cChar
        EndIf
    Next nFor

    If lPulaLn
        cRet += CRLF
    EndIf
Return cRet
