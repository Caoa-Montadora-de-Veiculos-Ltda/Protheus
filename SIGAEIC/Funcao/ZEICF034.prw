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
Local _aArea := GetArea()
Local _cCadastro    := OemToAnsi("Pedido de Compras")   
Local _cTitle  	    := OemToAnsi("Pedido de Compras Pendentes")   
Local _aSays	    := {}
Local _aButtons	    := {}
Local _aPar    	    := {}
Local _aRet    	    := {}
Local _nRet			:= 0
Local _cProcessoDe := Space(TamSX3("W6_PO_NUM")[1])  As Character

Default _cCodProd   := Space(Len(SB1->B1_COD))

Begin Sequence 
    aAdd(_aPar,{1,OemToAnsi("Informar Processo : ") ,_cProcessoDe			,/*"@!"*/	,".T."	,"SW6PO" 	,".T."	,100,.F.}) 
	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem  como objetivo verificar divergencias referente NCM.")) 
	aAdd(_aSays,OemToAnsi("Informar processo para verificar NCM.")) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,_cTitle,@_aRet,,,.T.,,,,"ZEICF034",.T.,.T.) 	}})

	FormBatch( _cCadastro, _aSays, _aButtons )
	If _nRet <> 1
	    Break
	Endif
	If Len(_aRet) == 0
    	Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1)   
    	Break 
    Endif

	FwMsgRun(,{ |_oSay| ZEICF034PR(_aRet, @_oSay ) }, "Aguarde Analisando Registros ", "Aguarde...")  

    RestArea(_aArea)
End Sequence
Return Nil


/*/{Protheus.doc} ZEICF034PR
//processa dados e gera log
@param  	 
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Grava log das inconsistencias encontradas
@project
@history
/*/
Static Function ZEICF034PR(_aRet, _oSay )
Local _cProcessoDe  := _aRet[1]                             As Character
Local _cAliasPesq   := GetNextAlias()                       As Character
Local _cArqTRB      := ""                                   As Character

Local _nReg         := 0                                    As Numeric
Local _nLidos       := 0                                    As Numeric

Begin Sequence 

	//montar regra procura de pontos
	BeginSql Alias _cAliasPesq //Define o nome do alias temporÃ¡rio 
		SELECT 	SW6.R_E_C_N_O_ NREGSW6
                , SW7.R_E_C_N_O_ NREGSW7
                , SW8.R_E_C_N_O_ NREGSW8
                , SB1.R_E_C_N_O_ NREGSB1
		FROM  %Table:SW6% SW6 
        JOIN %table:SW7% SW7
            ON SW7.%notDel%
            AND SW7.W7_FILIAL   =   %XFilial:SW7%
            AND SW7.W7_HAWB     =   SW6.W6_HAWB  
            AND SW7.W7_PO_NUM   =   %Exp:_cProcessoDe%
        JOIN %Table:SW8% SW8
            ON SW8.%notDel%
            AND SW8.W8_FILIAL   =   %XFilial:SW8%
            AND SW8.W8_HAWB     =   SW7.W7_HAWB  
            AND SW8.W8_INVOICE  =   SW7.W7_INVOICE 
            AND SW8.W8_EX_NCM   =   SW7.W7_EX_NCM  
            AND SW8.W8_PO_NUM   =   SW7.W7_PO_NUM 
        LEFT JOIN %Table:SB1% SB1
            ON  SB1.%notDel%
            AND SB1.B1_FILIAL   =   %XFilial:SB1%
            AND SB1.B1_COD      =   SW7.W7_COD_I 
            AND SB1.B1_POSIPI   <>  SW7.W7_NCM
            AND SB1.B1_POSIPI   <>  SW8.W8_TEC
        WHERE  SW6.%notDel%
            AND SW6.W6_FILIAL   =   %XFilial:SW6%
            AND SW6.W6_PO_NUM   =   SW7.W7_PO_NUM   
            AND SW6.W6_NF_ENT   = ' ' 
            AND SW6.W6_SE_NF    = ' ' 
            AND SW6.W6_DT_NF    = ' '
	EndSql
	If (_cAliasPesq)->(Eof())
		_cMens := "Nao existe dados para este processo"  
        FWAlertWarning(OemToAnsi(_cMens),"ATENÇÃO")        
		Break
	Endif
    //Monta a quantidade de registros para processar
	(_cAliasPesq)->(DbGotop())
    DbSelectArea(_cAliasPesq)
 	Count To _nReg 
	(_cAliasPesq)->(DbGotop())
   
    //Criar Tabela Temporaria para gravar Log
    ZEICF034TB(@_cArqTRB)     
    _nLidos := 0
	(_cAliasPesq)->(DbGoTop())
	While (_cAliasPesq)->(!Eof())
        _nLidos ++
		_oSay:SetText("Aguarde Analisando Registros " + StrZero(_nReg,7)+ " Reg. Processados "+StrZero(_nLidos,7)  )
		ProcessMessage()

        SW7->(DbGoto((_cAliasPesq)->NREGSW7))
        SW8->(DbGoto((_cAliasPesq)->NREGSW8))
        SW6->(DbGoto((_cAliasPesq)->NREGSW6))

        If (_cAliasPesq)->NREGSB1 == 0
            _cLogWrite := ("Erro Código não existente na SB1 " + SW7->W7_COD_I)
            ZEICF034LG(_cArqTRB, _cLogWrite, SW7->W7_PO_NUM)
            (_cAliasPesq)->(DbSkip())
            Loop
        EndIf
        //Caso exista SB1      
        SB1->(DbGoto((_cAliasPesq)->NREGSB1))    
        If AllTrim(SB1->B1_POSIPI) <> AllTrim(SW7->W7_NCM)
            _cLogWrite += ("Erro NCM diferente na SW7 Produto " + SW7->W7_COD_I)
            ZEICF034LG(_cArqTRB, _cLogWrite, SW7->W7_PO_NUM)
        ElseIf AllTrim(SB1->B1_POSIPI) <> AllTrim(SW8->W8_NCM)
            _cLogWrite += ("Erro NCM diferente na SW8 " + SW8->W8_COD_I)
            ZEICF034LG(_cArqTRB, _cLogWrite, SW7->W7_PO_NUM)
        Endif 
        (_cAliasPesq)->(DbSkip())
    EndDo 
    //Verificr se preencheu Log para imprimir
    (_cArqTRB)->(GoTop())
    If (_cArqTRB)->(Eof())
		_cMens := "Nao localizada inconsistencis de dados para este processo"  
        FWAlertWarning(OemToAnsi(_cMens),"ATENÇÃO")        
		Break
   Endif  
    Processa({|| ZEICF034IP(_cArqTRB) },"Gerando Relatorio de Log... "+"[ZEICF034]")

End Sequence
If ValType(_cArqTRB) == "C" .And. !Empty(_cArqTRB) .And. Select(_cArqTRB) <> 0
    (_cArqTRB)->(DbCloseArea())
    Ferase(_cArqTRB+GetDBExtension())
Endif 
If Select(_cAliasPesq) <> 0
    (_cAliasPesq)->(DbCloseArea())
    Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil


/*/{Protheus.doc} ZEICF034TB
//cria tabela temporria
@param  	 
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Grava log das inconsistencias encontradas
@project
@history
/*/
Static Function ZEICF034TB(_cArqTRB)
Local _aStruLog     := {}                                   As Array
//Local _cAliaTab     := GetNextAlias()                       As Character
Local _cIndice                                              As Character
Local _cChaveInd                                            As Character

    AADD(_aStruLog,{"LOG"    ,"C",280,0})
    AADD(_aStruLog,{"PO_NUM" ,"C",030,0}) 

    _cArqTRB    := Criatrab(_aStruLog,.T.)
	_cIndice    := CriaTrab(Nil,.F.)
    _cChaveInd  := "PO_NUM"

    DbCreate( _cArqTRB , _aStruLog , "TOPCONN" )
	dbUseArea( .T., __LocalDriver, _cArqTRB , _cArqTRB, .F., .F. )
    dbCreateIndex( _cArqTRB ,_cChaveInd )

Return Nil


/*/{Protheus.doc} ZEIC034
//Gravr log na tabela temporria
@param  	 
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Grava log das inconsistencias encontradas
@project
@history
/*/
Static Function ZEICF034LG(_cArqTRB, _cLogWrite, _cPO_NUM)
    If ! (_cArqTRB)->(dbSeek(_cLogWrite))
        RecLock(_cArqTRB, .T.)
        (_cArqTRB)->LOG      := _cLogWrite
        (_cArqTRB)->PO_NUM   := _cPO_NUM
        (_cArqTRB)->( msUnlock() )
        _cLogWrite := ' '
   Endif
Return Nil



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
Static Function ZEICF034IP(_cArqTRB)
    Local oReport
    Private _cQuebra := " "
    If TRepInUse()	//verifica se relatorios personalizaveis esta disponivel
        oReport := ReportDef(_cArqTRB)
        oReport:SetTotalInLine(.F.)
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
Static Function ReportDef(_cArqTRB)
    Local oReport
    Local oSection1
    oReport := TReport():New("ZEICF034IP","Log",,{|oReport| PrintReport(oReport,_cArqTRB)},"Este relatorio irá imprimir Log")
    oSection1 := TRSection():New(oReport,OemToAnsi("Log"),{_cArqTRB})
    TRCell():New(oSection1  ,"PO_NUM"   ,"_cArqTRB" ,"PO_NUM"  ,PesqPict("SW7","W7_PO_NUM"),TamSX3("W7_PO_NUM")[1],/*lPixel*/,{||(_cArqTRB)->PO_NUM})
    TRCell():New(oSection1  ,"LOG"      ,"_cArqTRB" ,"LOG"     ,"@!"                        ,200                  ,/*lPixel*/,{||(_cArqTRB)->LOG})

    oSection1:Cell("PO_NUM") :SetHeaderAlign("RIGHT")
    oSection1:Cell("LOG")    :SetHeaderAlign("RIGHT")

    oReport:PrintDialog()
    	
Return oReport


/*/{Protheus.doc} ZEIC034
//imprime 
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Processo de Impressão Log das Inconsistencias encontradas
@project
@history
/*/
Static Function PrintReport(oReport,_cArqTRB)
Local oSection1 := oReport:Section(1)
    oSection1:SetTotalInLine(.F.)
    oSection1:SetTotalText("Total Geral  ")  // Imprime Titulo antes do Totalizador da Seção
    oReport:OnPageBreak(,.T.)

// Impressao da Primeira secao
    DbSelectArea(_cArqTRB)
    DbGoTop()

    oReport:SetMeter(RecCount())
    oSection1:Init()
    While  (_cArqTRB)->(!Eof())
        If oReport:Cancel()
            Exit
        EndIf
        oSection1:PrintLine()
        (_cArqTRB)->(DbSkip())
        oReport:IncMeter()
    EndDo
    oSection1:Finish()
Return Nil


