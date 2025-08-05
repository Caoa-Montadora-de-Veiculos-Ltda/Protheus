#INCLUDE "TOTVS.CH"
#INCLUDE "TopConn.ch"
#INCLUDE "RESTFUL.CH"
#Include "RWMAKE.Ch"
#Include "TBICONN.CH"
#Include "parmtype.ch"
#Include "PROTHEUS.CH"
#Include "FWMBROWSE.CH"

/*/{Protheus.doc} ZEICF034
Integração  Fução p/ verificar se o NCM da importação bate c/ do cadatro de produto
@author 	A.Carlos
@since 		04/08/2025
@version 	undefined
@param		
@type 		User Function
@client   	CAOA 
@return   	
@project 	

Z	-Customizado
EIC	- Modulo
F 	- Função
034 - Sequencial
/*/
User Function ZEICF034(SW2->W2_PO_NUM)
Local _lRet			:= .F.
Local _Encer        := ' '
Local _cAlias 		:= GetNextAlias()
Local _cB1cod       := " "
Local _cQy	        := " "
Local _cAliasPr     := "PRO"

Private _cLogWrite  := " "
Private _cStatus    := " Erro "

	BeginSql Alias _cAlias

		SELECT W6_FILIAL,W6_PO_NUM,W7_NCM,W7_COD_I,SW7.R_E_C_N_O_ NREGSW7,W8_TEC,W8_COD_I,SW8.R_E_C_N_O_ NREGSW8 
		FROM %table:SW6% SW6
		INNER JOIN %table:SW7% SW7
		ON W6_FILIAL  = %XFilial:SW7%   
		AND W6_PO_NUM = %Exp:W7_PO_NUM%
		AND SW7.%notDel%
		INNER JOIN %table:SW8% SW8
		ON W6_FILIAL  = %XFilial:SW7% 
		AND W6_PO_NUM = %Exp:W8_PO_NUM%
		AND SW8.%notDel%
		WHERE SW6.W6_FILIAL    = %XFilial:SW6% 
		    AND SW6.W6_NF_ENT  = %Exp:_Encer%
            AND SW6.W6_PO_NUM  = %Exp:SW2->W2_PO_NUM%
		AND SW6.%notDel%

	EndSql

    (_cAlias)->(dbGoTop())  

    If !(_cAlias)->(Eof()) 
 
        //Posicionar na SW7 ou SW8 para gravar os dados
        //IPO400MNU - criar opção no menu
        _cQy := " SELECT B1_COD,B1_POSIPI "   + CRLF 
        _cQy += "  FROM " + RetSQLName("SB1") + CRLF 
        _cQy += " WHERE " + CRLF 
        _cQy += " 	D_E_L_E_T_ = ' ' " + CRLF 
        _cQy += "   AND B1_FILIAL = '" + xfilial('SB1') + "' " + CRLF 
        _cQy += "   AND B1_COD    = '" + _cAlias->(W7_COD_I)   + "' "   + CRLF  

        TcQuery _cQy new Alias (_cAliasPro)

        cB1cod := (_cAliasPro)->B1_COD
        
        SW7->(DbGoto((_cAlias)->NREGSW7))

        IF !Empty(cB1cod) .AND. (_cAliasPro)->B1_POSIPI <> SW7->W7_NCM 

            //SW7->(RecLock("SW6",.F.))
			//SW7->W7_NCM := SB1->B1_POSIPI
			//SW7->(MsUnLock())
            //MsgInfo("Separador do arquivo invalido!!! " + cSeparador)
            _cLogWrite += ("Erro NCM diferente na SW7 ")
            GERALOG()
            Return

        ENDIF

        SW8->(DbGoto((_cAlias)->NREGSW8))

        IF !Empty(cB1cod) .AND. (_cAliasPro)->B1_POSIPI <> SW8->W8_TEC 

            //SW8->(RecLock("SW6",.F.))
			//SW8->W8_TEC := SB1->B1_POSIPI
			//SW8->(MsUnLock())
            _cLogWrite += ("Erro NCM diferente na SW8 ")
            GERALOG()
            Return

        ENDIF

        (_cAliasPro)->(DbCloseArea())

    Endif 

    If Select(_cAlias) <> 0
        (_cAlias)->(DbCloseArea())
        Ferase(_cAlias+GetDBExtension())
    Endif  

Return _lRet


/*/{Protheus.doc} ZEIC034

@param  	 
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Grava log das inconsistencias encontradas
@project
@history
/*/
Static Function GERALOG()
    dbSelectArea("TRB1")
    If !dbSeek(_cLogWrite)
        RecLock("TRB1",.T.)
        TRB1->PO_NUM       := SW2->W2_PO_NUM
        TRB1->LOG          := _cLogWrite
        //TRB1->EMISSAO      := _dData
        TRB1->( msUnlock() )
    Endif

Return()


/*/{Protheus.doc} ZEIC034
Importacao de planilha e geracao de log
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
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


/*/{Protheus.doc} ZEIC034
Importacao de planilha e geracao de log
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Impressão Log das Inconsistencias encontradas
@project
@history
/*/
Static Function ReportDef()
    Local oReport
    Local oSection1

    oReport := TReport():New("IMPEXC","Log",,{|oReport| PrintReport(oReport)},"Este relatorio irá imprimir Log")

    oSection1 := TRSection():New(oReport,OemToAnsi("Log"),{"TRB1"})

    TRCell():New(oSection1,"LOG","TRB1","LOG","@!",280)
    //TRCell():New(oSection1,"EMISSAO","TRB1","EMISSAO",PesqPict("SF1","F1_EMISSAO"),TamSX3("F1_EMISSAO")[1],/*lPixel,{|| (TRB1)->EMISSAO }*/)

    oSection1:Cell("LOG")    :SetHeaderAlign("RIGHT")
    oSection1:Cell("PO_NUM") :SetHeaderAlign("RIGHT")
    	
Return oReport


/*/{Protheus.doc} ZEIC034

@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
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

