#Include "Protheus.ch"
#Include "Topconn.ch"
#Include "Totvs.ch"

/*
=====================================================================================
Programa.:              ZFISR019
Autor....:              CAOA - Sandro Ferreira
Data.....:              13/08/2024
Descricao / Objetivo:   Relatório de Cabeçalho NF de Saída
Doc. Origem:            
Solicitante:            Micaellen Pereira Leal.
Uso......:              
Obs......:
=====================================================================================
*/

User Function ZFISR019()
    
	Local	aArea 		:= FwGetArea()
	Local	aPergs		:= {}
	Local	dDtEmiss	:= Ctod(Space(8)) 
    Local	cNumNF		:= Space(TamSX3('F3_NFISCAL')[1]) 
    Local	cSerieNF	:= Space(TamSX3('F3_SERIE')[1])
	Local 	cCli        := Space(TamSX3('A1_COD')[1])
//  Local 	cPedido		:= Space(TamSX3('C6_NUM')[1])
	
    Private cTabela     := GetNextAlias()
    Private cAliasTMP   := GetNextAlias()

    aAdd(aPergs, {1,"Emissao De"      ,dDtEmiss	,/*Pict*/ ,/*Valid*/	       ,/*F3*/   ,/*When*/ ,50 ,.F.}) //MV_PAR01
	aAdd(aPergs, {1,"Emissao Ate"     ,dDtEmiss	,/*Pict*/ ,MV_PAR02 > MV_PAR01 ,/*F3*/   ,/*When*/ ,50 ,.F.}) //MV_PAR02
	aAdd(aPergs, {1,"Nota Fiscal De"  ,cNumNF	,/*Pict*/ ,/*Valid*/	       ,"SF2"	 ,/*When*/ ,50 ,.F.}) //MV_PAR03
	aAdd(aPergs, {1,"Nota Fiscal Ate" ,cNumNF	,/*Pict*/ ,/*Valid*/	       ,"SF2"	 ,/*When*/ ,50 ,.F.}) //MV_PAR04
    aAdd(aPergs, {1,"Serie"			  ,cSerieNF	,/*Pict*/ ,/*Valid*/	       ,"_SF1SE" ,/*When*/ ,50 ,.F.}) //MV_PAR05
    aAdd(aPergs, {1,"Cliente De"	  ,cCli	    ,/*Pict*/ ,/*Valid*/	       ,"SA1"	 ,/*When*/ ,50 ,.F.}) //MV_PAR06
	aAdd(aPergs, {1,"Cliente Ate"	  ,cCli	    ,/*Pict*/ ,/*Valid*/	       ,"SA1"	 ,/*When*/ ,50 ,.F.}) //MV_PAR07
//  aAdd(aPergs, {1,"Pedido De"		  ,cPedido	,/*Pict*/ ,/*Valid*/	       ,"SC6"	 ,/*When*/ ,50 ,.F.}) //MV_PAR08
//  aAdd(aPergs, {1,"Pedido Ate"	  ,cPedido	,/*Pict*/ ,/*Valid*/	       ,"SC6"	 ,/*When*/ ,50 ,.F.}) //MV_PAR09

	If ParamBox(aPergs, "Informe os parâmetros para Nota Fiscal de saída", , , , , , , , , .T., .T.)
		 Processa({|| fGeraExce()})
	EndIf

	FWRestArea(aArea)
Return



/*/{Protheus.doc} fGeraExce
Criacao do arquivo Excel na funcao ZFISR019
@author sandro Ferreira
@since 13/08/2024
@version 1.0
@type function
/*/
 
Static Function fGeraExce()
    Local cQryDad  := ""
    Local oFWMsExcel
    Local oExcel
    Local cArquivo   := GetTempPath() + "ZFISR019.xml"
    Local cWorkSheet := "Notas Fiscais de Saida"
    Local cWorkSh    := "Notas Fiscais de Saida Canceladas"
    Local cTitulo    := "Notas Fiscais de Saida"
    Local cTitul     := "Notas Fiscais de Saida Canceladas"
    Local cCGC  	 := ''  
    Local cCodigo	 := ''    
    Local cLoja 	 := ''
    Local cCliFor	 := ''
    Local cInsc 	 := ''
    Local _cArquivo  := GetTempPath() + "ZFISR019.xml"               As Character    
    Local _cMsg                                                      As Character 
    Local _aCpoExcel := {}                                           As Array
    Local _aPasta    := {}                                           As Array     
 
    Local nAtual := 0
    Local nTotal := 0
    Local _nLidos                                                    As Numeric
    Local _nTotal                                                    As Numeric
    Local _nPos                                                      As Numeric  
    Private QRY_DAD   := GetNextAlias()

    If Select(QRY_DAD) > 0
		(QRY_DAD)->(DbCloseArea())
	EndIf
     
    //Montando consulta de dados

    cQryDad := " "                                                              + CRLF
    cQryDad += " WITH SF3VALORES AS ( "                                         + CRLF    
    cQryDad += " SELECT "                                                       + CRLF
    cQryDad += "     SF3.F3_NFISCAL		AS NOTA_FISCAL "                        + CRLF   
    cQryDad += "       	 , SF3.F3_SERIE			AS SERIE  "                     + CRLF
    cQryDad += "      	 , SF3.F3_CLIEFOR		AS CODIGO"                      + CRLF
    cQryDad += "      	 , SF3.F3_LOJA			AS LOJA"                        + CRLF
    cQryDad += "     	 , SF3.F3_TIPO       	AS TIPO"                        + CRLF
    cQryDad += " 		 , SUM(SF3.F3_VALCONT)  AS VALOR_CONTABIL"              + CRLF
    cQryDad += "         , SUM(SF3.F3_BASEICM)  AS BASE_ICMS"                   + CRLF
    cQryDad += "         , SUM(SF3.F3_VALICM)   AS VAL_ICMS"                    + CRLF
    cQryDad += "         , SUM(SF3.F3_ISENICM)  AS ICMS_ISENTO"                 + CRLF
    cQryDad += "         , SUM(SF3.F3_OUTRICM)  AS ICMS_OUTROS"                 + CRLF
    cQryDad += "         , SUM(SF3.F3_ICMSDIF)  AS ICMS_DIFAL"                  + CRLF
    cQryDad += "         , SUM(SF3.F3_BASERET)  AS BASE_SUBST"                  + CRLF
    cQryDad += "         , SUM(SF3.F3_ICMSRET)  AS VALOR_SUBST"                 + CRLF
    cQryDad += "         , SUM(SF3.F3_BASEIPI)  AS BASE_IPI"                    + CRLF
    cQryDad += "     , CASE  WHEN SUM(SF3.F3_VALIPI) < 3"                       + CRLF
    cQryDad += "               THEN 0"                                          + CRLF 
    cQryDad += "            ELSE SUM(SF3.F3_VALIPI)"                            + CRLF 
    cQryDad += "      END VAL_IP"                                               + CRLF 
    cQryDad += "     , SUM(SF3.F3_ISENIPI)  AS IPI_ISENTO"                      + CRLF 
    cQryDad += "     , SUM(SF3.F3_OUTRIPI)  AS IPI_OUTROS"                      + CRLF 
    cQryDad += "     , SUM(SF3.F3_DESPESA)  AS OUTRAS_DESPESAS"                 + CRLF 
    cQryDad += "     , SUM(SF3.F3_VALOBSE)  AS DESCONTO"                        + CRLF 
    cQryDad += "     , SUM(SF3.F3_BASIMP6)  AS BASE_PIS"                        + CRLF 
    cQryDad += "     , SUM(SF3.F3_VALIMP6)  AS VALOR_IPI"                       + CRLF 
    cQryDad += "     , SUM(SF3.F3_BASIMP5)  AS BASE_COF"                        + CRLF 
    cQryDad += "     , CASE  WHEN SUM(SF3.F3_VALIMP5) < 3"                      + CRLF  
    cQryDad += "                         THEN 0"                                + CRLF 
    cQryDad += "                         ELSE SUM(SF3.F3_VALIMP5)"              + CRLF  
    cQryDad += "                     END VALOR_COF"                             + CRLF  
    cQryDad += "             , SUM(SF3.F3_BASEPS3)  AS PIS_ST_ZFM"              + CRLF 
    cQryDad += "             , SUM(SF3.F3_VALPS3)   AS VAL_PISSTZFM"            + CRLF 
    cQryDad += "             , SUM(SF3.F3_BASECF3)  AS COF_ST_ZFM"              + CRLF 
    cQryDad += "             , SUM(SF3.F3_VALCF3)   AS VAL_COFST_ZFM"           + CRLF 
    cQryDad += "             , MAX(SF3.F3_DTCANC)   AS DTCANC"                  + CRLF 
    cQryDad += "             , MIN(SF3.R_E_C_N_O_)  AS NREGSF3"                 + CRLF 
    cQryDad += "             , MIN(SF2.R_E_C_N_O_)  AS NREGSF2"                 + CRLF 
    cQryDad += "  	FROM " + RetSQLName('SF3') + " SF3"                         + CRLF 
    cQryDad += "      INNER JOIN " + RetSQLName('SF2') + " SF2 "                + CRLF 
    cQryDad += "  	    ON SF2.F2_FILIAL   = '" + FWxFilial('SF2') + "' "       + CRLF 
    cQryDad += "  	    AND SF2.F2_DOC     = SF3.F3_NFISCAL"                    + CRLF 
    cQryDad += "  	    AND SF2.F2_SERIE   = SF3.F3_SERIE"                      + CRLF  
    cQryDad += "  		AND SF2.F2_CLIENTE = SF3.F3_CLIEFOR"                    + CRLF  
    cQryDad += "  		AND SF2.F2_LOJA    = SF3.F3_LOJA "                      + CRLF 
    cQryDad += "  		AND SF2.F2_EMISSAO BETWEEN  '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'"       + CRLF 
    cQryDad += "      WHERE SF3.D_E_L_E_T_ 		= ' ' "                         + CRLF 
    cQryDad += "  		AND SF3.F3_FILIAL       = '" + FWxFilial('SF3') + "' "  + CRLF 
    cQryDad += "          AND SF3.F3_CLIEFOR   BETWEEN  '" + MV_PAR06 + "' AND '" + MV_PAR07 + "'"               + CRLF
    cQryDad += "          AND SF3.F3_NFISCAL   BETWEEN  '" + MV_PAR03 + "' AND '" + MV_PAR04 + "'"               + CRLF 
    cQryDad += "  		AND ("                                                  + CRLF  
    cQryDad += "  		        SF3.F3_EMISSAO  BETWEEN '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'"   + CRLF   
    cQryDad += "  		    OR  SF3.F3_DTCANC   BETWEEN '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'"   + CRLF 
    cQryDad += "  		    ) "                                                 + CRLF 
    cQryDad += "       GROUP BY SF3.F3_NFISCAL, SF3.F3_SERIE, SF3.F3_CLIEFOR, SF3.F3_LOJA, SF3.F3_TIPO"          + CRLF 
    cQryDad += "      	ORDER BY DTCANC"                                        + CRLF 
    cQryDad += "     						) "                                 + CRLF     
    cQryDad += "      	SELECT SF3VALORES.*"                                    + CRLF  
    cQryDad += "      	       ,SA1.R_E_C_N_O_ NREGSA1"                         + CRLF 
    cQryDad += "  	    FROM SF3VALORES"                                        + CRLF  
    cQryDad += "  	    LEFT JOIN " + RetSQLName('SA1') + " SA1"                + CRLF  
    cQryDad += "  	        ON 	SA1.A1_FILIAL  = '" + FWxFilial('SA1') + "'"    + CRLF  
    cQryDad += "  	        AND SA1.A1_COD     = SF3VALORES.CODIGO "            + CRLF 
    cQryDad += "  	        AND SA1.A1_LOJA    = SF3VALORES.LOJA"               + CRLF  
    cQryDad += "  	        AND SA1.D_E_L_E_T_ = ' ' "                          + CRLF 

    //Executando consulta e setando o total da regua
     DbUseArea( .T., "TOPCONN", TcGenQry(,,cQryDad), QRY_DAD, .T., .T. )
    DbSelectArea(QRY_DAD)
    If (QRY_DAD)->(EoF())
        _cMsg := "Não localizado dados para os parametros informados ! "
        FWAlertInfo(OemToAnsi(_cMsg),"Atenção!")
        Break 
    Endif 
    
    //PASTA QUE SERÃO CRIADAS PARA PROCESSO
    _aPasta := {}
    Aadd(_aPasta, {"Notas Fiscais de Saídas Canceladas", "Notas Fiscais de Saídas Canceladas"})
    Aadd(_aPasta, {"Notas Fiscais de Saídas"           , "Notas Fiscais de Saídas"})

    //Preparar dados para criação excel     
    //FWMsExcel():AddColumn(< cWorkSheet >, < cTable >, < cColumn >, < nAlign >, < nFormat >, < lTotal >)-> NIL
    _aCpoExcel := {}

    Aadd(_aCpoExcel, {"CNPJ"            , 1, 1, .F., "SA2"              ,"A2_CGC"                       })
    Aadd(_aCpoExcel, {"INS_EST"         , 1, 1, .F., "SA2"              ,"A2_INSCR"                     })
    Aadd(_aCpoExcel, {"CODIGO"          , 1, 1, .F., "SF2"              ,"F2_CLIENTE"                   })
    Aadd(_aCpoExcel, {"LOJA"            , 1, 1, .F., "SF2"              ,"F2_LOJA"                      })
    Aadd(_aCpoExcel, {"CLIENTE"         , 1, 1, .F., "SA2"              ,"A2_NOME"                      })
    Aadd(_aCpoExcel, {"ESTADO"          , 1, 1, .F., "SA2"              ,"A2_EST"                       })
    Aadd(_aCpoExcel, {"NOTA_FISCAL"     , 1, 1, .F., "SF2"              ,"F2_DOC"                       })
    Aadd(_aCpoExcel, {"SERIE"           , 1, 1, .F., "SF2"              ,"F2_SERIE"                     })
    Aadd(_aCpoExcel, {"TIPO"            , 1, 1, .F., "SF2"              ,"F2_TIPO "                     })
    Aadd(_aCpoExcel, {"FORMULARIO"      , 1, 1, .F., "SF2"              ,"F2_FORMUL"                    })
    Aadd(_aCpoExcel, {"ESPECIE"         , 1, 1, .F., "SF2"              ,"F2_ESPECIE"                   })
    Aadd(_aCpoExcel, {"CFOP"            , 1, 1, .F., "SF3"              ,"F3_CFO"                       })
    Aadd(_aCpoExcel, {"DT_EMISSAO"      , 2, 4, .F., "SF2"              ,"F2_EMISSAO"                   })    
    Aadd(_aCpoExcel, {"DT_SAiDA"        , 2, 4, .F., "SF2"              ,"F2_EMISSAO"                   })
    Aadd(_aCpoExcel, {"DATA LANCAMENTO" , 2, 4, .F., "SF2"              ,"F2_EMISSAO"                   })
    Aadd(_aCpoExcel, {"VALOR_ITENS"     , 3, 2, .F., "SF2"              ,"F2_VALMERC"                   })
    Aadd(_aCpoExcel, {"VALOR_CONTABIL"  , 3, 2, .F., "QRY_DAD"          ,"VALOR_CONTABIL"               })
    Aadd(_aCpoExcel, {"BASE_ICMS"       , 3, 2, .F., "QRY_DAD"          ,"BASE_ICMS"                    })
    Aadd(_aCpoExcel, {"VAL_ICMS"        , 3, 2, .F., "QRY_DAD"          ,"VAL_ICMS"                     })
    Aadd(_aCpoExcel, {"ICMS_ISENTO"     , 3, 2, .F., "QRY_DAD"          ,"ICMS_ISENTO"                  })
    Aadd(_aCpoExcel, {"ICMS_OUTROS"     , 3, 2, .F., "QRY_DAD"          ,"ICMS_OUTROS"                  })
    Aadd(_aCpoExcel, {"ICMS_DIFAL"      , 3, 2, .F., "QRY_DAD"          ,"ICMS_DIFAL"                   })
    Aadd(_aCpoExcel, {"BASE_SUBST "     , 3, 2, .F., "QRY_DAD"          ,"BASE_SUBST"                   })
    Aadd(_aCpoExcel, {"VALOR_SUBST"     , 3, 2, .F., "QRY_DAD"          ,"VALOR_SUBST"                  })
    Aadd(_aCpoExcel, {"BASE_IPI"        , 3, 2, .F., "QRY_DAD"          ,"BASE_IPI"                     })
    Aadd(_aCpoExcel, {"VAL_IPI"         , 3, 2, .F., "QRY_DAD"          ,"VAL_IPI"                      })
    Aadd(_aCpoExcel, {"IPI_ISENTO"      , 3, 2, .F., "QRY_DAD"          ,"IPI_ISENTO"                   })
    Aadd(_aCpoExcel, {"IPI_OUTROS"      , 3, 2, .F., "QRY_DAD"          ,"IPI_OUTROS"                   })
    Aadd(_aCpoExcel, {"OUTRAS_DESPESAS" , 3, 2, .F., "QRY_DAD"          ,"OUTRAS_DESPESAS"              })
    Aadd(_aCpoExcel, {"DESCONTO"        , 3, 2, .F., "QRY_DAD"          ,"DESCONTO"                     })
    Aadd(_aCpoExcel, {"BASE_PIS"        , 3, 2, .F., "QRY_DAD"          ,"BASE_PIS"                     })
    Aadd(_aCpoExcel, {"VALOR_PIS"       , 3, 2, .F., "QRY_DAD"          ,"VALOR_IPI"                    })
    Aadd(_aCpoExcel, {"BASE_COF"        , 3, 2, .F., "QRY_DAD"          ,"BASE_COF"                     })
    Aadd(_aCpoExcel, {"VALOR_COF"       , 3, 2, .F., "QRY_DAD"          ,"VALOR_COF"                    })
    Aadd(_aCpoExcel, {"CHAVE"           , 1, 1, .F., "QRY_DAD"          ,"SF2.F2_CHVNFE"                })
    Aadd(_aCpoExcel, {"PIS_ST_ZFM"      , 3, 2, .F., "QRY_DAD"          ,"PIS_ST_ZFM"                   })
    Aadd(_aCpoExcel, {"VAL_PISSTZFM"    , 3, 2, .F., "QRY_DAD"          ,"VAL_PISSTZFM"                 })
    Aadd(_aCpoExcel, {"COF_ST_ZFM"      , 3, 2, .F., "QRY_DAD"          ,"COF_ST_ZFM"                   })
    Aadd(_aCpoExcel, {"VAL_COFST_ZFM"   , 3, 2, .F., "QRY_DAD"          ,"VAL_COFST_ZFM"                })
    Aadd(_aCpoExcel, {"OBSERVACAO"      , 1, 1, .F., "QRY_DAD"          ,"OBSF3"                        })
    Aadd(_aCpoExcel, {"USERINC"         , 1, 1, .F., "USERF"            ,"F2_USERLGI"                   })
    Aadd(_aCpoExcel, {"USERALT"         , 1, 1, .F., "USERF"            ,"F2_USERLGA"                   }) 

    //Definindo o tamanho da regua
    Count To _nTotal
    (QRY_DAD)->(ProcRegua(_nTotal))
    (QRY_DAD)->(DbGoTop())
     
    //Cria a planilha do excel
    // If MV_PAR0 == 1
    oFWMsExcel := FWMSExcel():New()

    For _nPos := 1 To Len(_aPasta)
        oFWMsExcel:AddworkSheet(_aPasta[_nPos,1])
    Next

    //Percorrendo os dados da query
    _nLidos     := 0  
    _nPasta     := 0       

    While (QRY_DAD)->(!EoF()) .And. Len(_aPasta) >= _nPasta
        //Incrementando a regua
        IncProc("Adicionando registro " + cValToChar(_nLidos) + " de " + cValToChar(_nTotal) + "...")
        _nPasta ++

        While (QRY_DAD)->(!EoF()) .And. Len(_aPasta) >= _nPasta
        //Incrementando a regua
        IncProc("Adicionando registro " + cValToChar(_nLidos) + " de " + cValToChar(_nTotal) + "...")
        _nPasta ++
        //Criando a Tabela e as colunas
        oFWMsExcel:AddTable(_aPasta[_nPasta,1], _aPasta[_nPasta,2])
        //Cabeçalho
        For _nPos := 1 To Len(_aCpoExcel)
	        oFWMsExcel:AddColumn(_aPasta[_nPasta,1], _aPasta[_nPasta,2], _aCpoExcel[_nPos,1], _aCpoExcel[_nPos,2], _aCpoExcel[_nPos,3], _aCpoExcel[_nPos,4])
        Next _nPos 
        _lCancelado := .F.
        While (QRY_DAD)->(!EoF()) .And. _nPasta > 0
            _nLidos     ++
            _nRegSA1    := 0
            IncProc("Adicionando registro " + cValToChar(_nLidos) + " de " + cValToChar(_nTotal) + "...")
            SF2->(DbGoto((QRY_DAD)->NREGSF2))
            SF3->(DbGoto((QRY_DAD)->NREGSF3))
            SA1->(DbGoto((QRY_DAD)->NREGSA1))
            //Caso seja item cancelado e esteja na primeira pasta zerar posições e imprimir em branco eof
            If _nPasta == 1 .And. Empty(SF3->F3_DTCANC) 
                SF1->(DbGoto(0))
                SF3->(DbGoto(0))
                SA1->(DbGoto(0))
                _lCancelado := .T.
                //Verificar teoricamente não precisara ja foi criado a pasta e estara vazio
                //Exit 
            Endif 
            //Peparar os registros para gravação
            _aGrava := {}
            For _nPos := 1 To Len(_aCpoExcel)
                If _nRegSA1 > 0
                    //tratar
                Endif 
                If !Empty(_aCpoExcel[_nPos, 5])
                    _cAlias     := _aCpoExcel[_nPos, 5]
                    _cCampo     := _aCpoExcel[_nPos, 6]
                    _xVar       := ""
                    If _cAlias == "QRY_DAD"
                        _xVar   := FieldGet(FieldPos(_cCampo))
                    ElseIf _cAlias == "USERF"     
                        _xVar   := ZFISR19C( _cCampo, _aCpoExcel, _nPos )
                    Else 
                        _xVar   := (_cAlias)->(FieldGet(FieldPos(_cCampo)))
                    Endif     
                Else 
                    //No caso de precisar variaveis ou execcutar funções será por aqui
                    _xVar := If(_aCpoExcel[_nPos, 2] == 2,DtoC(Space(08)), ;
                                  If(_aCpoExcel[_nPos, 2] == 3,0, ;
                                  Space(01) ))    
                Endif     
                //Caso não tenha localizado
                If _xVar == nIL 
                    _xVar := If(_aCpoExcel[_nPos, 2] == 2,DtoC(Space(08)), ;
                                  If(_aCpoExcel[_nPos, 2] == 3,0, ;
                                  Space(01) ))    
                Endif 
                Aadd(_aGrava, _xVar)
            Next 
            If Len(_aGrava) > 0 
                //Adicionando uma nova linha
                oFWMsExcel:AddRow(_aPasta[If(_nPasta==0,1,_nPasta),1], _aPasta[If(_nPasta==0,1,_nPasta),2], _aGrava )
            Endif 
            If _lCancelado  //Se não tem dados cancelados
                Exit
            Endif  
            (QRY_DAD)->(DbSkip())
            //caso seja a primeira pasta e ja não tem item cancelado sair
            If _nPasta == 1 .And. Empty(SF3->F3_DTCANC) 
                Exit
            Endif 
                    EndDo  
    EndDo
EnD Sequence

If Select((QRY_DAD)) <> 0
	(QRY_DAD)->(DbCloseArea())
	Ferase(QRY_DAD+GetDBExtension())
Endif 

If _nLidos > 0
    //Ativando o arquivo e gerando o xml
    oFWMsExcel:Activate()
    oFWMsExcel:GetXMLFile(_cArquivo)

    //Abrindo o excel e abrindo o arquivo xml
    oExcel := MsExcel():New()
    oExcel:WorkBooks:Open(_cArquivo)
    oExcel:SetVisible(.T.)
    oExcel:Destroy()
Endif      
Return Nil


/*/{Protheus.doc} ZFISR19B(cCliente,_cLoja)
    Função para Verificar se o Cliente esta cadastrado
    @type  Function
    @author A.Oliveira
    @since 05/09/2024
    @version 1.0
    @example
/*/
Static Function ZFISR19B( _cCliente, _cLoja )
Local _cAliasPesq	:= GetNextAlias()               As Character
Local _nRegSA1      := 0                            As Numeric

Default _cLoja      := ""

Begin Sequence
	BeginSql Alias _cAliasPesq
		SELECT SA1.R_E_C_N_O_ AS NREGSA1  
		FROM 	%Table:SA1% SA1
		WHERE	SA1.%notDel%
		    AND A1_FILIAL		= %xFilial:SA1% 		 
            AND A1_COD          = %Exp:_cCliente%
            AND A1_LOJA         = %Exp:_cLoja%       
	EndSql      
	If (_cAliasPesq)->(Eof()) 
		Break  
	Endif 
    _nRegSA1 := (_cAliasPesq)->NREGSA1
End Sequence	
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _nRegSA1



/*/{Protheus.doc} ZFISR19C
    Função para Verificar se o Cliente esta cadastrado
    @type  Function
    @author A.Oliveira
    @since 05/09/2024
    @version 1.0
    @example
/*/
Static Function ZFISR19C( _cCampo, _aCpoExcel, _nPos )
Local _xRet

    If Upper(AllTrim(_cCampo)) == "F2_USERLGI"
        _xRet := SF1->(FWLeUserlg("F2_USERLGI")) 
    ElseIf Upper(AllTrim(_cCampo)) == "F2_USERLGA"
        _xRet := SF1->(FWLeUserlg("F2_USERLGA"))
    Else 
         _xRet := If(_aCpoExcel[_nPos, 2] == 2,DtoC(Space(08)), ;
                    If(_aCpoExcel[_nPos, 2] == 3,0, ;
                    Space(01) ))    
    Endif 
Return _xRet   
