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
@client   	CAOA _NUM
@return   	
@project 	

Z	-Customizado
EIC	- Modulo
F 	- Função
034 - Sequencial
/*/
User Function ZEICF034()
Local _lRet			:= .F.
Local _Encer        := ' '
Local _cAlias 		:= GetNextAlias()
Local _cB1cod       := " "
Local _cQuery       := " "
Local _cQy	        := " "
Local _cAliPro      := "PRO"
Local _aPergs       := {}
Local _aRet		    := {}

Private _cPO_NUM    := " "
Private _cLogWrite  := " "
Private _cStatus    := " Erro "
Private _cProcde    := " "
Private _cProcate   := " "
Private _aCelulas   := {}
Private _aStruLog   := {}

    AADD(_aCelulas,{'PO_NUM',"A",04,'C',30,0})  

    AADD(_aStruLog,{"LOG"    ,"C",280,0})
    AADD(_aStruLog,{"PO_NUM" ,"C",030,0}) 

    _cArqTRB   := Criatrab(_aStruLog,.T.)
	_cIndice   := CriaTrab(Nil,.F.)
    _cChaveInd := "PO_NUM"

	If Select("TRB1") > 0
		dbSelectArea("TRB1")
		dbCloseArea()
        TCDelFile(_cArqTRB)
	EndIf

    dbCreate( _cArqTRB , _aStruLog , "TOPCONN" )
	dbUseArea( .T., __LocalDriver, _cArqTRB , "TRB1", .F., .F. )
    dbCreateIndex( _cArqTRB ,_cChaveInd )

    If Select(_cAlias) <> 0
        (_cAlias)->(DbCloseArea())
        Ferase(_cAlias+GetDBExtension())
    Endif 

    DbSelectArea( "SW6"  )
    DbSelectArea( "SW7"  )
    DbSelectArea( "SW8"  )
    dbSelectArea( "TRB1" )
	dbSetOrder(1)

    aAdd(_aPergs, {1 ,"Processo De"	 ,Space(TamSX3("W6_PO_NUM")[1]),""	,""    ,"SW6_1" ,""    ,080,.F. })
    aAdd(_aPergs, {1 ,"Processo Até" ,Space(TamSX3("W6_PO_NUM")[1]),""	,".T." ,"SW6_1" ,".T." ,080,.F. })

    IF ParamBox( _aPergs ,"Informar processo para verificar NCM" ,@_aRet )

        _cProcde  := _aRet[1]
        _cProcate := _aRet[2]

        if Empty(_cProcde) .or. Empty(_cProcate)
            Return()
        EndIf

        //_cQuery := " "
		_cQuery += "SELECT W6_FILIAL,W6_PO_NUM,SW7.W7_PO_NUM W7P,SW7.W7_COD_I,SW7.R_E_C_N_O_ NREGSW7"
    	//_cQuery += ", SW8.W8_PO_NUM W8P,SW7.W7_COD_I,SW8.R_E_C_N_O_ NREGSW8" 
		_cQuery += " FROM " + RetSqlName("SW6") + " SW6"
		_cQuery += " INNER JOIN " + RetSqlName("SW7") + " SW7" 
		_cQuery += " ON W7_FILIAL  = '" + XFilial("SW6") + "' "  
		_cQuery += " AND W7_PO_NUM = SW6.W6_PO_NUM  "
		_cQuery += " AND SW7.D_E_L_E_T_ = ' '"
		/*_cQuery += " INNER JOIN " + RetSqlName("SW8") + " SW8" 
		_cQuery += " ON W8_FILIAL  = '" + XFilial("SW6") + "' "  
		_cQuery += " AND W8_PO_NUM = SW6.W6_PO_NUM "
		_cQuery += " AND SW8.D_E_L_E_T_ = ' '"*/
		_cQuery += " WHERE SW6.W6_FILIAL= '" + XFilial("SW6") + "' "
		_cQuery += "     AND SW6.W6_NF_ENT = '" + _Encer + "' "
        _cQuery += "     AND SW6.W6_PO_NUM BETWEEN '"+ _cProcde +"' AND '"+ _cProcate +"' "
        _cQuery += " AND SW6.D_E_L_E_T_ = ' '"

		DbUseArea( .T., "TOPCONN", TcGenQry( ,, _cQuery ), _cAlias, .F., .T. )

//        TcQuery _cQuery new alias (_cAlias)

       (_cAlias)->(dbGoTop())   

       While !(_cAlias)->(Eof())

            SW7->(DbGoto((_cAlias)->NREGSW7))

            While ((_cAlias)->W7P = SW7->W7_PO_NUM .AND. !(_cAlias)->(Eof())) 

                If Select(_cAliPro) <> 0
                    (_cAliPro)->(DbCloseArea())
                    Ferase(_cAliPro+GetDBExtension())
                Endif 

                //Posicionar na SW7 ou SW8 para gravar os dados
                _cQy := " SELECT B1_COD,B1_POSIPI "   + CRLF 
                _cQy += "  FROM " + RetSQLName("SB1") + CRLF 
                _cQy += " WHERE " + CRLF 
                _cQy += " 	D_E_L_E_T_ = ' ' " + CRLF 
                _cQy += "   AND B1_FILIAL = '" + xfilial('SB1') + "' " + CRLF 
                _cQy += "   AND B1_COD    = '" + (_cAlias)->W7_COD_I  + "' "   + CRLF  

                TcQuery _cQy new Alias (_cAliPro)

                _cB1cod  := (_cAliPro)->B1_COD
                _cPO_NUM := SW7->W7_PO_NUM

                IF !Empty(_cB1cod) .AND. (_cAliPro)->B1_POSIPI <> SW7->W7_NCM 

                    //SW7->(RecLock("SW6",.F.))
                    //SW7->W7_NCM := SB1->B1_POSIPI
                    //SW7->(MsUnLock())
                    //MsgInfo("Separador do arquivo invalido!!! " + cSeparador)
                    _cLogWrite += ("Erro NCM diferente na SW7 Produto " + SW7->W7_COD_I)
                    GERALOG()
                    //Return

                ENDIF
                
                (_cAlias)->(DbSkiP())
                LOOP
            Enddo

/*            SW8->(DbGoto((_cAlias)->NREGSW8))

            While ((_cAlias)->W8P = SW8->W8_PO_NUM .AND. !(_cAlias)->(Eof()))

                If Select(_cAliPro) <> 0
                    (_cAliPro)->(DbCloseArea())
                    Ferase(_cAliPro+GetDBExtension())
                Endif 

                //Posicionar na SW7 ou SW8 para gravar os dados
                _cQy := " SELECT B1_COD,B1_POSIPI "   + CRLF 
                _cQy += "  FROM " + RetSQLName("SB1") + CRLF 
                _cQy += " WHERE " + CRLF 
                _cQy += " 	D_E_L_E_T_ = ' ' " + CRLF 
                _cQy += "   AND B1_FILIAL = '" + xfilial('SB1') + "' " + CRLF 
                _cQy += "   AND B1_COD    = '" + (_cAlias)->W8_COD_I  + "' " + CRLF  

                TcQuery _cQy new Alias (_cAliPro)

                _cB1cod  := (_cAliPro)->B1_COD
                _cPO_NUM := SW8->W8_PO_NUM

                IF !Empty(_cB1cod) .AND. (_cAliPro)->B1_POSIPI <> SW8->W8_TEC 

                    //SW8->(RecLock("SW6",.F.))
                    //SW8->W8_TEC := SB1->B1_POSIPI
                    //SW8->(MsUnLock())
                    _cLogWrite += ("Erro NCM diferente na SW8 " + SW8->W8_COD_I)
                    GERALOG()
                    //Return

                ENDIF

            End
*/
            (_cAlias)->(DbSkiP())

       End

    ENDIF 

    If Select(_cAlias) <> 0
        (_cAlias)->(DbCloseArea())
        Ferase(_cAlias+GetDBExtension())
    Endif 

    dbSelectArea("TRB1")
    dbGotop()
    If TRB1->(!EOF())
        Processa({|| IMPEXC() },"Gerando Relatorio de Log... "+"[ZEICF034]")
    Else
        // Fecha o arquivo e remove o excel da memoria
        //cBuffer := Space(512)
        //ExeDLLRun2(nHdl, CMD_CLOSEWORKBOOK, @cBuffer)
        //ExecInDLLClose(nHdl)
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
        TRB1->LOG      := _cLogWrite
        TRB1->PO_NUM   := _cPO_NUM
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

    oSection1 := TRSection():New(oReport,OemToAnsi("Log"),{"TRB"})

    TRCell():New(oSection1,"LOG","TRB1","LOG","@!",280)
    TRCell():New(oSection1,"PO_NUM","TRB1","PO_NUM",PesqPict("SW7","W7_PO_NUM"),TamSX3("F1_EMISSAO")[1],/*lPixel,{|| (TRB1)->EMISSAO }*/)

    oSection1:Cell("LOG")    :SetHeaderAlign("RIGHT")
    oSection1:Cell("PO_NUM") :SetHeaderAlign("RIGHT")

    oReport:PrintDialog()
    	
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
