#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"
#include "TOTVS.ch"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "FWBROWSE.CH"
#Include "FWMVCDEF.CH"

#define CRLF chr(13) + chr(10)  

/*/{Protheus.doc} ZCTBF002
GAP693  - Rateio - Movimentação x Rateio Realizado - Base Movimentação
@author     DAC - Denilso 
@since      22/07/2026
@version    1.0
@obs        

/*/
User Function ZCTBF002()
Local _aArea := GetArea()
Local _cMes         := Space(02)
Local _cAno         := Space(04)
Local _cCadastro    := OemToAnsi("Data Movimento de / até")   
Local _cTitle  	    := OemToAnsi("Data Movimento de / até")   
Local _aSays	    := {}
Local _aButtons	    := {}
Local _aPar    	    := {}
Local _aRet    	    := {}
Local _nRet			:= 0

Default _cCodProd   := Space(Len(SB1->B1_COD))

Begin Sequence

	aAdd(_aPar,{3,OemToAnsi("Tipo Analise"), 1 ,{"Movmto X Rateio","Regras X Rateio"}	,80,"",.T.})  //BY PASS / 1=Sim 2=Nao
    aAdd(_aPar,{1,OemToAnsi("Mes Ref. : ")  ,_cMes	    ,"@R 99"		    ,".T."	,"" ,".T."	,100,.T.}) 
    aAdd(_aPar,{1,OemToAnsi("Ano Ref. : ")  ,_cAno		,"@R 9999"		    ,".T."	,""	,".T."	,100,.T.}) 

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem  como objetivo demonstrar valores de Rateio")) 
	aAdd(_aSays,OemToAnsi("baseados nas regras e ou movimentações.")) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,_cTitle,@_aRet,,,.T.,,,,"ZCTBF002",.T.,.T.) 	}})

    //FormBatch(cTitulo, aMensagens, aBotões, bValid, nAltura, nLargura)
	FormBatch( _cCadastro, _aSays, _aButtons )
	If _nRet <> 1
	    Break
	Endif
	If Len(_aRet) == 0
    	Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1)   
    	Break 
    Endif

	FwMsgRun(,{ |_oSay| ZCTBRat01(_aRet, @_oSay ) }, OemToAnsi("Selecionando dados para a montagem de dados para analise"), OemToAnsi("Aguarde..."))  

    RestArea(_aArea)
End Sequence
Return Nil

/*/{Protheus.doc} ZPECF034PR
Processar Pedido de Compras Pendentes
@author     DAC - Denilso 
@since      22/07/2026
@version    1.0
@obs        
/*/
Static Function ZCTBRat01(_aRet, _oSay)
Local _nTipo    := _aRet[1]     As Numeric
Local _cMes     := _aRet[2]     As Character
Local _cAno     := _aRet[3]     As Character
Local _dDataDe                  As Date
Local _dDataAte                 As Date
Local _cAliasPesq               As Character//:= GetNextAlias()
Local _cWhere                   As Character
Local _nPos                     As Numeric
Local _aBrwCab                  As Array
Local _aStru                    As Array
Local _oTable                   As Object
Local _aCpoCab                  As Array
Local _cQuery                   As Character    
   
Begin Sequence

    If Empty(_nTipo) .Or. Empty(_cMes) .Or. Empty(_cAno) 
		FWAlertWarning("Necessário preencher todos os parâmetros corretamente !", "ATENÇÃO")
        Break
    Endif

    If Val(_cMes) <= 0 .Or. Val(_cMes) > 12
		FWAlertWarning("Mes de referencia invalido !", "ATENÇÃO")
        Break
    Endif

    If Val(_cAno) <= 0 .Or. Len(AllTrim(_cAno)) < 4  
		FWAlertWarning("Ano de referencia invalido !", "ATENÇÃO")
        Break
    Endif


    _aCpoCab := {}

    If _nTipo == 2
   	    aAdd( _aCpoCab, {"TMP"  , "COD_REGRA"      , "C","Rateio"           , 10        , 0, "@!",.T.})  
   	    aAdd( _aCpoCab, {"TMP"  , "CTQ_DESC"       , "C","Descricao"        , 30        , 0, "@!",.T.})  
   	    aAdd( _aCpoCab, {"TMP"  , "CTQ_TIPO"       , "C","Tipo"             , 01        , 0, "@!",.T.})  
   	    aAdd( _aCpoCab, {"TMP"  , "CTQ_CTORI"      , "C","CT Ori"           , 20        , 0, "@!",.T.})  
   	    aAdd( _aCpoCab, {"TMP"  , "CTQ_CCORI"      , "C","CC Ori"           , 20        , 0, "@!",.T.})  
    Endif 
   	aAdd( _aCpoCab, {"TMP"  , "CTA_MOVMES"      , "C","Cta Mov Mes"     , 20        , 0, "@!",.T.})  
   	aAdd( _aCpoCab, {"TMP"  , "CC_MOVMES"       , "C","Custo Mov Mes"   , 15        , 2, "@!",.T.})  

   	aAdd( _aCpoCab, {"TMP"  , "SLD_MESRAT"      , "N","Saldo Mes Ratear", 15        , 2, "@E 999,999,999.99",.T.})  
   	aAdd( _aCpoCab, {"TMP"  , "RAT_DEBITO"      , "N","Rateio Debito"   , 15        , 2, "@E 999,999,999.99",.T.})  
   	aAdd( _aCpoCab, {"TMP"  , "RAT_CREDIT"      , "N","Rateio Credito"  , 15        , 2, "@E 999,999,999.99",.T.})  
    If _nTipo == 1
   	    aAdd( _aCpoCab, {"TMP"  , "DIFERENCA"       , "N","Diferença"       , 15        , 2, "@E 999,999,999.99",.T.})  
    Endif
   	aAdd( _aCpoCab, {"TMP"  , "HIST_CT2"        , "C","Historico"       , 50        , 0, "@!",.T.})  
    If _nTipo == 1
   	    aAdd( _aCpoCab, {"TMP"  , "COD_REGRA"       , "C","Cod. Regra"      , 10        , 0, "@!",.T.})  
   	    aAdd( _aCpoCab, {"TMP"  , "ST_REGRA"        , "C","Status Regra"    , 10        , 0, "@!",.T.})  
   	    aAdd( _aCpoCab, {"TMP"  , "ANALISE"         , "C","Análise"         , 05        , 0, "@!",.T.})  
    Endif 
 	//aAdd( _aCpoCab, {"TMP"  , "NRECNO"          , "N","Recno Pedido"    , 10        , 0, "@!",.F. /*não ncluir no browse*/})

    _aBrwCab    := {}
    _aStru      := {}  //Estrutura do Banco
    For _nPos := 1 To Len(_aCpoCab)
        If Len(_aCpoCab[_nPos]) == 3
            _aTamSx3 := TamSX3(_aCpoCab[_nPos,2])
            If _aCpoCab[_nPos,Len(_aCpoCab[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aBrwCab,{ RetTitle(_aCpoCab[_nPos,2]),;    //titulo
                                _aCpoCab[_nPos,2],;             //campo
                                _aTamSx3[03],;                  //tipo
                                _aTamSx3[01],;                  //tamanho
                                _aTamSx3[02],;                  //decimal
                             PesqPict(_aCpoCab[_nPos,1],_aCpoCab[_nPos,2]);  //pict
                          })
            Endif
            Aadd(_aStru, {_aCpoCab[_nPos,02], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })
        Else  
            If _aCpoCab[_nPos,Len(_aCpoCab[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aBrwCab,{ _aCpoCab[_nPos,4],;             //titulo
                                _aCpoCab[_nPos,2],;             //campo
                                _aCpoCab[_nPos,3],;             //tipo
                                _aCpoCab[_nPos,5],;             //tamanho    
                                _aCpoCab[_nPos,6],;             //decimal
                                _aCpoCab[_nPos,7];              //pict
                                })
            Endif
            Aadd(_aStru, { _aCpoCab[_nPos,02], _aCpoCab[_nPos,03], _aCpoCab[_nPos,05], _aCpoCab[_nPos,06] })
        Endif
    Next

    _oTable := FWTemporaryTable():New()
    _oTable:SetFields(_aStru)
    _oTable:AddIndex("INDEX1", {"CTA_MOVMES"    , "CC_MOVMES"} )
    _oTable:AddIndex("INDEX2", {"CC_MOVMES"     , "CTA_MOVMES"} )
    _oTable:Create()
    _cAliasPesq := _oTable:GetAlias()

    _cTable := _oTable:GetRealName()

	_cWhere     := ""

    _cQuery := " INSERT INTO "+_cTable+"                                                                                    "+(Chr(13)+Chr(10))
    _cQuery += " ("
    For _nPos := 01 To Len(_aStru)
        _cQuery += _aStru[_nPos,1]
        _cQuery += ", "
    NEXT _nPos
    _cQuery += " D_E_L_E_T_, R_E_C_N_O_ "  
    _cQuery += " )"+ CRLF

    _dDataDe := StoD(StrZero(Val(_cAno),4)+StrZero(Val(_cMes),2)+"01")
    _dDataAte := LastDate(_dDataDe)

    If _nTipo == 1
        _cQuery +=  ZMovRatMov(_dDataDe, _dDataAte)
    Else 
        _cQuery +=  ZMovRateRegra(_dDataDe, _dDataAte)
    Endif 

	nStatus := TCSqlExec(_cQuery)
    If (nStatus < 0)
		FWAlertWarning("TCSQLError() " + TCSQLError(), "Registros Cabeçalho")
        Break    
    Endif

    (_cAliasPesq)->(DbGoTop())
	If (_cAliasPesq)->(Eof())
		FWAlertWarning("Não existem dados para visualizar", "ATENÇÃO")
		Break
	Endif

    ZCTBRatBrw(_nTipo,  _cAliasPesq, _aBrwCab)

End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	//Ferase(_cTable+GetDBExtension())
    _oTable:Delete()
Endif      
Return Nil


/*/{Protheus.doc} ZPECF034BW
Visualizar Pedidos de Compras Pendentes
@author     DAC - Denilso 
@since      22/07/2026
@version    1.0
@obs        
/*/
Static Function ZCTBRatBrw(_nTipo,  _cAliasPesq, _aBrwCab)
Local _cTitulo      := "Rateios "       As Character
Local _aSeek        := {}               As Array
Local _aFilter      := {}               As Array
Local _nPos                             As Numeric
Local _oBrw                             As Object

Begin Sequence

    For _nPos := 1 To Len(_aBrwCab)
      	Aadd(_aFilter,{ _aBrwCab[_nPos,2],;     //campo
			            _aBrwCab[_nPos,1],;     //titulo
        	            _aBrwCab[_nPos,3],;     //tipo
        	            _aBrwCab[_nPos,4],;     //tamanho    
        	            _aBrwCab[_nPos,5],;     //decimal
        	            _aBrwCab[_nPos,6];      //pict
        	})

		If _aBrwCab[_nPos,2] $ "CTA_MOVMES;CC_MOVMES"
    		aAdd(_aSeek,{_aBrwCab[_nPos,1],;     //titulo	
						    {{"",;
						        _aBrwCab[_nPos,3],; //tipo
						        _aBrwCab[_nPos,4],;	//tamanho
						        _aBrwCab[_nPos,5],;	//decimal	
						        _aBrwCab[_nPos,1],;	//titulo 
						        _aBrwCab[_nPos,6];  //pict
						    }}})
        Endif
    Next

	DbSelectArea(_cAliasPesq)
 	_oBrw := FWMBrowse():New()
	_oBrw:SetCanSaveArea(.T.)	//abertura de mais de uma  browse
	_oBrw:SetTemporary(.T.)
    //_oBrw:SetOwner(_oTPanel01)
    _oBrw:SetAlias(_cAliasPesq)	
	_ObrW:SetMenuDef('')
	_oBrW:SetDescription(_cTitulo)		//Definimos o título que será exibido como método SetDescription
	_ObrW:SetFields(_aBrwCab)
    _ObrW:SetIgnoreARotina(.T.)         // Indica que a mbrowse, ira ignorar a variavel private aRotina na construção das opções de menu.
    _ObrW:SetWalkThru(.F.)
    _ObrW:DisableConfig()               // Desabilita a utilização do Browse
    _ObrW:SetAmbiente(.F.)              //Habilita a utilização da funcionalidade Ambiente no Browse
    _ObrW:SetFixedBrowse(.T.)
	_ObrW:DisableDetails()
    _oBrW:SetFixedBrowse(.T.)
    _oBrW:SetSeek(.T.,_aSeek) 			//Habilita a utilização da pesquisa de registros no Browse
    _oBrW:SetUseFilter(.T.)
	_oBrW:SetDBFFilter(.T.)
	_oBrW:SetFilterDefault( "" ) 		//Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	_oBrW:SetFieldFilter(_aFilter)
	_oBrW:SetCanSaveArea(.T.)			//abertura de mais de uma  browse
    _ObrW:ForceQuitButton()     
    //Legenda da grade, é obrigatório carregar antes de montar as colunas
    If _nTipo == 1
        _ObrW:AddLegend("AllTrim(ANALISE) <> 'NOK'  "  ,"BLUE"     ,"OK")
	    _ObrW:AddLegend("AllTrim(ANALISE) == 'NOK'  "  ,"GREEN"    ,"Divergente")
    Endif
 	_oBrW:lHeaderClick := .T.

  	_oBrW:AddButton("Fechar"		, { || MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)

   //Ativamos a classe
    _ObrW:Refresh(.T.)
	_ObrW:Activate()
End Sequence 
Return Nil



/*/{Protheus.doc} ZMovRatMov
//Montar Rateios
@author DAC denilso
@since 23/07/2023
@version 1.0
@return Nil
@type User function
/*/
Static Function ZMovRatMov(_dDataDe, _dDataAte)
Local _cQuery := ""
    _cQuery += "WITH CTB_MOV AS " + CRLF //--CTE PARA BUSCAR AS MOVIMENTAÇÕES QUE IRÃO SER RATEADAS A PARTIR DA ORIGEM DA CTQ
    _cQuery += "    ( "                                                                                                 + CRLF
    _cQuery += "       SELECT CASE "                                                                                    + CRLF     
    _cQuery += "                WHEN CT2.CT2_DC = '1' THEN CT2.CT2_DEBITO "                                             + CRLF
    _cQuery += "                WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CREDIT "                                             + CRLF
    _cQuery += "            END                                             AS CONTA "                                  + CRLF
    _cQuery += "            ,CASE "                                                                                     + CRLF
    _cQuery += "                WHEN CT2.CT2_DC = '1' THEN CT2.CT2_CCD "                                                + CRLF
    _cQuery += "                WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CCC "                                                + CRLF
    _cQuery += "            END                                             AS CENTRO_CUSTO "                           + CRLF
    _cQuery += "            ,SUM(CASE WHEN CT2.CT2_DC = '1' THEN CT2.CT2_VALOR ELSE 0 END)  AS VALOR_DEBITO "           + CRLF
    _cQuery += "            ,SUM(CASE WHEN CT2.CT2_DC = '2' THEN CT2.CT2_VALOR ELSE 0 END)  AS VALOR_CREDITO "          + CRLF
    _cQuery += "            ,SUM(CASE WHEN CT2.CT2_DC = '1' THEN CT2.CT2_VALOR ELSE 0 END) -   SUM(CASE WHEN CT2.CT2_DC = '2' THEN CT2.CT2_VALOR ELSE 0 END)  AS SALDO  " + CRLF
    _cQuery += "        FROM U_CXZLUY_PR.CT2010 CT2 "                                                                   + CRLF
    _cQuery += "        WHERE CT2.CT2_FILIAL    = '"+FwXFilial("CT2")+"' "                                              + CRLF    
    _cQuery += "            AND CT2.CT2_DATA        BETWEEN '" + DtoS(_dDataDe) + "' AND '" + DtoS(_dDataAte) + "' "    + CRLF
    _cQuery += "            AND CT2.CT2_LOTE        NOT IN ('003200') "                                                 + CRLF
    _cQuery += "            AND ( (SUBSTR(CT2.CT2_DEBITO,1,1) = '5' OR SUBSTR(CT2.CT2_CREDIT,1,1) = '5' ) AND ( SUBSTR(CT2.CT2_CCD,1,1) = '3' OR SUBSTR(CT2.CT2_CCC,1,1) = '3' ) ) " + CRLF
    _cQuery += "            AND CT2.D_E_L_E_T_      = ' ' "                                                             + CRLF
    _cQuery += "        GROUP BY "                                                                                      + CRLF
    _cQuery += "            CASE "                                                                                      + CRLF
    _cQuery += "                WHEN CT2.CT2_DC = '1' THEN CT2.CT2_DEBITO "                                             + CRLF
    _cQuery += "                WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CREDIT "                                             + CRLF
    _cQuery += "            END "                                                                                       + CRLF
    _cQuery += "            ,CASE "                                                                                     + CRLF
    _cQuery += "                WHEN CT2.CT2_DC = '1' THEN CT2.CT2_CCD "                                                + CRLF
    _cQuery += "                WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CCC "                                                + CRLF
    _cQuery += "            END "                                                                                       + CRLF
    _cQuery += "    ), "                                                                                                + CRLF
    _cQuery += "    RATEIO AS --CTE PARA BUSCAR OS VALORES RATEADOS "                                                   + CRLF
    _cQuery += "    ( "                                                                                                 + CRLF
    _cQuery += "        SELECT  CT2.CT2_HIST "                                                                          + CRLF
    _cQuery += "                ,SUM(CASE WHEN CT2.CT2_DC = '1' THEN CT2.CT2_VALOR ELSE 0 END) AS VALOR_DEBITO "        + CRLF
    _cQuery += "                ,SUM(CASE WHEN CT2.CT2_DC = '2' THEN CT2.CT2_VALOR * -1  ELSE 0 END) AS VALOR_CREDITO " + CRLF
    _cQuery += "        FROM U_CXZLUY_PR.CT2010 CT2 "                                                                   + CRLF
    _cQuery += "        WHERE CT2.CT2_FILIAL    = '"+FwXFilial("CT2")+"' "                                              + CRLF    
    _cQuery += "            AND CT2.CT2_DATA        BETWEEN '" + DtoS(_dDataDe) + "' AND '" + DtoS(_dDataAte) + "' "    + CRLF
    _cQuery += "            AND CT2.CT2_LOTE        IN ('003200') "                                                     + CRLF
    _cQuery += "            AND ( (SUBSTR(CT2.CT2_DEBITO,1,1) = '5' OR SUBSTR(CT2.CT2_CREDIT,1,1) = '5' ) AND ( SUBSTR(CT2.CT2_CCD,1,1) = '3' OR SUBSTR(CT2.CT2_CCC,1,1) = '3' ) ) " + CRLF
    _cQuery += "            AND CT2.D_E_L_E_T_      = ' ' "                                                             + CRLF
    _cQuery += "        GROUP BY CT2.CT2_HIST "                                                                         + CRLF
    _cQuery += "    ), "                                                                                                + CRLF
    _cQuery += "    REGRAS AS --CTE PARA BUSCAR AS REGRAS DO RATEIO "                                                   + CRLF        
    _cQuery += "    ( "                                                                                                 + CRLF
    _cQuery += "        SELECT  DISTINCT CTQ.CTQ_RATEIO "                                                               + CRLF    
    _cQuery += "                ,CTQ.CTQ_DESC "                                                                         + CRLF
    _cQuery += "                ,CTQ.CTQ_TIPO "                                                                         + CRLF
    _cQuery += "                ,CTQ.CTQ_CTORI "                                                                        + CRLF
    _cQuery += "                ,CTQ.CTQ_CCORI "                                                                        + CRLF
    _cQuery += "                ,CTQ.CTQ_MSBLQL "                                                                       + CRLF
    _cQuery += "        FROM U_CXZLUY_PR.CTQ010 CTQ "                                                                   + CRLF    
    _cQuery += "        WHERE CTQ.CTQ_FILIAL = '" + FwXFilial("CTQ") + "' "                                             + CRLF
    _cQuery += "        AND CTQ.CTQ_RATEIO >= '100000' "                                                                + CRLF
    _cQuery += "        AND CTQ.D_E_L_E_T_ = ' ' "                                                                      + CRLF
    _cQuery += "    ) "                                                                                                 + CRLF
    _cQuery += "SELECT  NVL(CTB_MOV.CONTA,' ')              AS CONTA_MOV_MES "                                          + CRLF
    _cQuery += "        ,NVL(CTB_MOV.CENTRO_CUSTO,' ')      AS CCUSTO_MOV_MES "                                         + CRLF
    _cQuery += "        ,NVL(CTB_MOV.SALDO,0)               AS SALDO_MES_RATEAR "                                       + CRLF
    _cQuery += "        ,NVL(RATEIO.VALOR_DEBITO,0)         AS RATEADO_DEBITO "                                         + CRLF
    _cQuery += "        ,NVL(RATEIO.VALOR_CREDITO,0)        AS RATEADO_CREDITO "                                        + CRLF
    _cQuery += "        ,( NVL(CTB_MOV.SALDO,0) + NVL(RATEIO.VALOR_DEBITO,0) + NVL(RATEIO.VALOR_CREDITO,0) ) AS DIFERENCA " + CRLF
    _cQuery += "        ,NVL(RATEIO.CT2_HIST,' ')           AS HISTORICO_CT2 "                                          + CRLF
    _cQuery += "        ,NVL(REGRAS.CTQ_RATEIO,' ')         AS COD_REGRA "                                              + CRLF
    _cQuery += "        ,CASE  "                                                                                        + CRLF
    _cQuery += "            WHEN REGRAS.CTQ_MSBLQL = '2' THEN 'ATIVA' "                                                 + CRLF
    _cQuery += "            WHEN REGRAS.CTQ_MSBLQL = '1' THEN 'INATIVA' "                                               + CRLF    
    _cQuery += "            ELSE 'SEM REGRA' "                                                                          + CRLF                                                                           
    _cQuery += "        END                                             AS STATUS_REGRA "                               + CRLF
    _cQuery += "        ,CASE "                                                                                         + CRLF    
    _cQuery += "            WHEN ( NVL(CTB_MOV.SALDO,0) + NVL(RATEIO.VALOR_DEBITO,0) + NVL(RATEIO.VALOR_CREDITO,0) ) > 1 THEN 'NOK' "   + CRLF 
    _cQuery += "            WHEN ( NVL(CTB_MOV.SALDO,0) + NVL(RATEIO.VALOR_DEBITO,0) + NVL(RATEIO.VALOR_CREDITO,0) ) < -1 THEN 'NOK' "  + CRLF
    _cQuery += "            ELSE 'OK' "                                                                                 + CRLF
    _cQuery += "        END                                             AS ANALISE "                                    + CRLF
    _cQuery += "        ,' '                    AS  D_E_L_E_T_ "				                                        + CRLF       
    _cQuery += "        ,ROW_NUMBER() OVER (ORDER BY CTB_MOV.CONTA, CTB_MOV.CENTRO_CUSTO)     AS  R_E_C_N_O_ "			+ CRLF        

    _cQuery += "FROM CTB_MOV "                                                                                          + CRLF       
    _cQuery += "    LEFT JOIN RATEIO "                                                                                  + CRLF
    _cQuery += "        ON RATEIO.CT2_HIST LIKE ('RATEIO-'||RTRIM(NVL(CTB_MOV.CONTA,' ') )||'-'||RTRIM(NVL(CTB_MOV.CENTRO_CUSTO,' '))||'%' ) " + CRLF
    _cQuery += "    LEFT JOIN REGRAS "                                                                                  + CRLF
    _cQuery += "        ON REGRAS.CTQ_CTORI = CTB_MOV.CONTA "                                                           + CRLF
    _cQuery += "        AND REGRAS.CTQ_CCORI = CTB_MOV.CENTRO_CUSTO "                                                   + CRLF
Return _cQuery	



/*/{Protheus.doc} ZMovRatRegra
//Montar Rateios
@author DAC denilso
@since 23/07/2023
@version 1.0
@return Nil
@type User function
/*/
Static Function ZMovRateRegra(_dDataDe, _dDataAte)
Local _cQuery := ""
  //--RELATORIO MENSAL RATEIO CUSTO - BASE REGRAS RATEIO

    _cQuery += " WITH REGRAS AS " + CRLF //--CTE PARA BUSCAR AS REGRAS DO RATEIO
    _cQuery += "    ( "                                                                                     + CRLF                                                                              
    _cQuery += "        SELECT  DISTINCT CTQ.CTQ_RATEIO "                                                   + CRLF
    _cQuery += "                ,CTQ.CTQ_DESC "                                                             + CRLF
    _cQuery += "                ,CTQ.CTQ_TIPO "                                                             + CRLF
    _cQuery += "                ,CTQ.CTQ_CTORI "                                                            + CRLF
    _cQuery += "                ,CTQ.CTQ_CCORI "                                                            + CRLF
    _cQuery += "        FROM U_CXZLUY_PR.CTQ010 CTQ "                                                       + CRLF
    _cQuery += "        WHERE CTQ.CTQ_FILIAL = '"+FwXFilial("CTQ")+"' "                                     + CRLF
    _cQuery += "            AND CTQ.CTQ_MSBLQL = '2' "                                                      + CRLF
    _cQuery += "            AND CTQ.CTQ_STATUS = '1' "                                                      + CRLF
    _cQuery += "            AND CTQ.CTQ_RATEIO >= '100000' "                                                + CRLF
    _cQuery += "            AND CTQ.D_E_L_E_T_ = ' ' "                                                      + CRLF
    _cQuery += "    ), "                                                                                    + CRLF
    _cQuery += "    CTB_MOV AS " + CRLF   //--CTE PARA BUSCAR AS MOVIMENTAÇÕES QUE IRÃO SER RATEADAS A PARTIR DA ORIGEM DA CTQ
    _cQuery += "    ( "                                                                                     + CRLF
    _cQuery += "       SELECT CASE "                                                                        + CRLF 
    _cQuery += "            WHEN CT2.CT2_DC = '1' THEN CT2.CT2_DEBITO "                                     + CRLF
    _cQuery += "            WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CREDIT "                                     + CRLF
    _cQuery += "        END                                             AS CONTA "                          + CRLF
    _cQuery += "        ,CASE "                                                                             + CRLF
    _cQuery += "            WHEN CT2.CT2_DC = '1' THEN CT2.CT2_CCD "                                        + CRLF
    _cQuery += "            WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CCC "                                        + CRLF
    _cQuery += "        END                                             AS CENTRO_CUSTO "                   + CRLF
    _cQuery += "        ,SUM(CASE WHEN CT2.CT2_DC = '1' THEN CT2.CT2_VALOR ELSE 0 END)  AS VALOR_DEBITO "   + CRLF
    _cQuery += "        ,SUM(CASE WHEN CT2.CT2_DC = '2' THEN CT2.CT2_VALOR ELSE 0 END)  AS VALOR_CREDITO "  + CRLF
    _cQuery += "        ,SUM(CASE WHEN CT2.CT2_DC = '1' THEN CT2.CT2_VALOR ELSE 0 END) -   SUM(CASE WHEN CT2.CT2_DC = '2' THEN CT2.CT2_VALOR ELSE 0 END)  AS SALDO " + CRLF 
    _cQuery += "        FROM U_CXZLUY_PR.CT2010 CT2 "                                                       + CRLF
    _cQuery += "        WHERE CT2.CT2_FILIAL    = '"+FwXFilial("CT2")+"' "                                  + CRLF
    _cQuery += "        AND CT2.CT2_DATA       BETWEEN '" + DtoS(_dDataDe) + "' AND '" + DtoS(_dDataAte) + "' "  + CRLF
    _cQuery += "        AND CT2.CT2_LOTE        NOT IN ('003200') "                                         + CRLF
    _cQuery += "        AND ( (SUBSTR(CT2.CT2_DEBITO,1,1) = '5' OR SUBSTR(CT2.CT2_CREDIT,1,1) = '5' ) AND ( SUBSTR(CT2.CT2_CCD,1,1) = '3' OR SUBSTR(CT2.CT2_CCC,1,1) = '3' ) ) " + CRLF
    _cQuery += "        AND CT2.D_E_L_E_T_      = ' ' "                                                     + CRLF
    _cQuery += "        GROUP BY "                                                                          + CRLF
    _cQuery += "                CASE "                                                                      + CRLF
    _cQuery += "                    WHEN CT2.CT2_DC = '1' THEN CT2.CT2_DEBITO "                             + CRLF
    _cQuery += "                    WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CREDIT "                             + CRLF
    _cQuery += "                END "                                                                       + CRLF
    _cQuery += "                ,CASE "                                                                     + CRLF    
    _cQuery += "                    WHEN CT2.CT2_DC = '1' THEN CT2.CT2_CCD "                                + CRLF
    _cQuery += "                    WHEN CT2.CT2_DC = '2' THEN CT2.CT2_CCC "                                + CRLF
    _cQuery += "                END "                                                                       + CRLF    
    _cQuery += "    ), "                                                                                    + CRLF
    _cQuery += "    RATEIO AS --CTE PARA BUSCAR OS VALORES RATEADOS "                                       + CRLF
    _cQuery += "    ( "                                                                                     + CRLF
    _cQuery += "        SELECT  CT2.CT2_HIST "                                                              + CRLF
    _cQuery += "                ,SUM(CASE WHEN CT2.CT2_DC = '1' THEN CT2.CT2_VALOR ELSE 0 END) AS VALOR_DEBITO "    + CRLF
    _cQuery += "                ,SUM(CASE WHEN CT2.CT2_DC = '2' THEN CT2.CT2_VALOR ELSE 0 END) AS VALOR_CREDITO "   + CRLF
    _cQuery += "        FROM U_CXZLUY_PR.CT2010 CT2 "                                                       + CRLF
    _cQuery += "        WHERE CT2.CT2_FILIAL    = '"+FwXFilial("CT2")+"' "                                  + CRLF
    _cQuery += "        AND CT2.CT2_DATA        BETWEEN '" + DtoS(_dDataDe) + "' AND '" + DtoS(_dDataAte) + "' "  + CRLF
    _cQuery += "        AND CT2.CT2_LOTE        IN ('003200') "                                             + CRLF
    _cQuery += "        AND ( (SUBSTR(CT2.CT2_DEBITO,1,1) = '5' OR SUBSTR(CT2.CT2_CREDIT,1,1) = '5' ) AND ( SUBSTR(CT2.CT2_CCD,1,1) = '3' OR SUBSTR(CT2.CT2_CCC,1,1) = '3' ) ) " + CRLF
    _cQuery += "        AND CT2.D_E_L_E_T_      = ' ' "                                                     + CRLF         
    _cQuery += "        GROUP BY CT2.CT2_HIST "                                                             + CRLF
    _cQuery += "    ) "                                                                                     + CRLF
    _cQuery += " SELECT  NVL(REGRAS.CTQ_RATEIO,' ')         AS COD_REGRA "                                              + CRLF
    _cQuery += "        ,REGRAS.CTQ_DESC "                                                                  + CRLF
    _cQuery += "        ,REGRAS.CTQ_TIPO "                                                                  + CRLF
    _cQuery += "        ,REGRAS.CTQ_CTORI "                                                                 + CRLF      
    _cQuery += "        ,REGRAS.CTQ_CCORI "                                                                 + CRLF

    _cQuery += "        ,NVL(CTB_MOV.CONTA,' ')             AS CONTA_MOV_MES "                              + CRLF
    _cQuery += "        ,NVL(CTB_MOV.CENTRO_CUSTO,' ')      AS CCUSTO_MOV_MES "                             + CRLF
    _cQuery += "        ,CASE "                                                                             + CRLF
    _cQuery += "            WHEN NVL(CTB_MOV.SALDO,0) >= 0 THEN NVL(CTB_MOV.SALDO,0)  "                      + CRLF
    _cQuery += "            ELSE NVL(CTB_MOV.SALDO,0) * -1 "                                                + CRLF
    _cQuery += "        END                                 AS SALDO_MES_RATEAR "                           + CRLF
    _cQuery += "        ,NVL(RATEIO.VALOR_DEBITO,0)         AS RATEADO_DEBITO "                             + CRLF
    _cQuery += "        ,NVL(RATEIO.VALOR_CREDITO,0)        AS RATEADO_CREDITO "                            + CRLF
    _cQuery += "        ,NVL(RATEIO.CT2_HIST,' ') "                                                         + CRLF
    _cQuery += "        ,' '                    AS  D_E_L_E_T_ "				                                        + CRLF       
    _cQuery += "        ,ROW_NUMBER() OVER (ORDER BY CTB_MOV.CONTA, CTB_MOV.CENTRO_CUSTO)     AS  R_E_C_N_O_ "			+ CRLF        

    _cQuery += " FROM REGRAS "                                                                              + CRLF   
    _cQuery += "    LEFT JOIN CTB_MOV "                                                                     + CRLF
    _cQuery += "        ON CTB_MOV.CONTA = REGRAS.CTQ_CTORI "                                               + CRLF
    _cQuery += "        AND CTB_MOV.CENTRO_CUSTO = REGRAS.CTQ_CCORI "                                       + CRLF
    _cQuery += "    LEFT JOIN RATEIO "                                                                      + CRLF
    _cQuery += "        ON RATEIO.CT2_HIST LIKE ('RATEIO-'||RTRIM(REGRAS.CTQ_CTORI)||'-'||RTRIM(REGRAS.CTQ_CCORI)||'%' ) "+ CRLF
 Return _cQuery	
