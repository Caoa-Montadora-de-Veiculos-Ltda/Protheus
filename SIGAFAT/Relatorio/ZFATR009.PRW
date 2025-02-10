#INCLUDE "PROTHEUS.CH" 
#Include "Topconn.ch"
#Include "TOTVS.ch"

#DEFINE _CEOL CHAR(13)+CHAR(10)

/*----------------------------------------------------------------------------------------------------------------------------------------------------------
{Protheus.doc} ZFATR009
Relatório  comparativo Pedidos Pendentes P12 x Autoware
@class		Nenhum
@from 		Nenhum
@param      Nenhum
@attrib     Nenhum
@protected  Nenhum
@author     DAC -Denilso
@version    P.12
@since      05/02/2025
@return     Nenhum
@sample   	Nenhum
@obs      	Nenhum 
@project   	GAP338|Criar relatório comparativo Pedidos Pendentes P12 x Autoware
@menu    	Não Definido
@history   
----------------------------------------------------------------------------------------------------------------------------------------------------------*/

User Function ZFATR009()
Local _oReport                  As Object
Local _cPerg   := "ZFATR009"    As Character

Begin Sequence 
	If FindFunction("TRepInUse") 
		//-- Interface de impressao
		_oReport := ReportDef(_cPerg)
		_oReport:PrintDialog()
	Else
		FWAlertWarning("Não esta configurado TREPORT","ATENÇÃO")
	EndIf
End Sequence
Return Nil


/*/{Protheus.doc} ReportDef
//Carregar objeto TREPORT 
@author DAC Denilso
@since 06/02/2025
@version 1.0
@parametro 		
@return     
@project   	GAP338|Criar relatório comparativo Pedidos Pendentes P12 x Autoware
@type Static function
/*/
Static Function ReportDef(_cPerg)
Local _oReport      As Object
Local _oSection     As Object
Local _cTitulo      As Character
 
Private cAliasTMP := GetNextAlias()

	_oReport:= TReport():New("ZFATR009", "Relatorio Comparativo Pedido Protheus x Pedidos AutoWare.", "ZFATR009", {|_oReport|  ReportPrint(_oReport)})
	_oReport:HideParamPage()     // Desabilita a impressao da pagina de parametros.
    _oReport:HideHeader()        //--Define que não será impresso o cabeçalho padrão da página
    _oReport:HideFooter()        //--Define que não será impresso o rodapé padrão da página
    //oReport:SetDevice(1)      //--Define o tipo de impressão selecionado. Opções: 1-Arquivo,2-Impressora,3-Email,4-Planilha, 5-Html e 6-PDF
    _oReport:SetPreview(.T.)     //--Define se será apresentada a visualização do relatório antes da impressão física
    //oReport:SetEnvironment(2) //--Define o ambiente para impressão 	Ambiente: 1-Server e 2-Client
    //oReport:SetEdit(.T.) 
  	//AjustaSX1(_cPerg)
	
	//Verifica os parâmetros selecionados via Pergunte
    Pergunte(_oReport:GetParam(),.F.)
	
	_cTitulo    := "Relatorio Comparativo Pedido Protheus x Pedidos AutoWare."
    //_oSection   := TRSection():New(oReport    ,"Colunas"    ,{cAliasTMP}) 
    _oSection := TRSection():New(_oReport,_cTitulo,{"VRK","VRJ","SA1","VE1","SB1","SC6","CD9","VV2" },/*{Array com as ordens do relatório}*/,/*Campos do SX3*/,/*Campos do SIX*/)   
  	_oSection:SetTotalInLine(.F.)

    TRCell():New( _oSection  ,"VRK_ITEPED"   ,"VRK"      ,"PEDIDO AUTOWARE"     )
    TRCell():New( _oSection  ,"VRJ_PEDCOM"   ,"VRJ"      ,"PEDIDO PROTHEUS"     )
    TRCell():New( _oSection  ,"VRJ_FORPAG"   ,"VRJ"      ,"FORMA DE PAGAMENTO"  )
    TRCell():New( _oSection  ,"VRJ_DATDIG"   ,"VRJ"      ,"DATA DO PEDIDO"      )
    //TRCell():New( oSection  ,"C5_XHREMIS"   ,"SC5"      ,"HORA DO PEDIDO")
    TRCell():New( _oSection  ,"VE1_DESMAR"   ,"VE1"      ,"MARCA"               )
    //TRCell():New( oSection  ,"C6_XUSUPVR"   ,"SC6"      ,"USUARIO")
    TRCell():New( _oSection  ,"A1_CGC"       ,"SA1"      ,"CNPJ DO CLIENTE"     )
    //TRCell():New( _oSection  ,"A1_COD"    ,"SA1"  ,"CODIGO DO CLIENTE"		)
    TRCell():New( _oSection  ,"A1_NOME"      ,"SA1"      ,"NOME DO CLIENTE"     )
    TRCell():New( _oSection  ,"A1_MUN"       ,"SA1"      ,"CIDADE DO CLIENTE"   )
    TRCell():New( _oSection  ,"A1_EST"       ,"SA1"      ,"ESTADO DO CLIENTE"   )
    TRCell():New( _oSection  ,"A1_GRPTRIB"   ,"SA1"      ,"GRP. TRIB"           )
    TRCell():New( _oSection  ,"VRK_ITEPED"   ,"VRK"      ,"ITEM"                )
    TRCell():New( _oSection  ,"PRODUTO"      ,/*ALIAS*/  ,"CODIGO DO PRODUTO"       , PesqPict( "SC6" , "C6_PRODUTO" )  , TamSX3("C6_PRODUTO")[1], /*lPixel*/   ,  {|| AllTrim(VRK->VRK_MODVEI)+AllTrim(VRK->VRK_SEGMOD) } )
    TRCell():New( _oSection  ,"B1_DESC"      ,"SB1"      ,"DESCRICAO DO PRODUTO")
    TRCell():New( _oSection  ,"VRK_MODVEI"   ,"VRK"      ,"MODELO DO VEICULO"   )
    TRCell():New( _oSection  ,"VVX_DESSEG"   ,"VVX"      ,"DES_SEG"             )
    TRCell():New( _oSection  ,"VRK_FABMOD"   ,"VRK"      ,"ANO FAB/MOD"         )
    TRCell():New( _oSection  ,"VRK_CORINT"   ,"VRK"      ,"COR INTERNA"         )
    TRCell():New( _oSection  ,"DCOR_INT"     ,/*ALIAS*/  ,"DESCRICAO COR INTERNA"   , PesqPict( "VX5" , "VX5_DESCRI" )  , 25                    , /*lPixel*/    ,  {|| ZFATR009LC('066', VRK->VRK_CORINT) } )
    TRCell():New( _oSection  ,"VRK_COREXT"   ,"VRK"      ,"COR EXTERNA"         )
    TRCell():New( _oSection  ,"DCOR_EXT"     ,/*ALIAS*/  ,"DESCRICAO COR EXTERNA"   , PesqPict( "VX5" , "VX5_DESCRI" )  , 25                    , /*lPixel*/    ,  {|| ZFATR009LC('067', VRK->VRK_COREXT) } )
    TRCell():New( _oSection  ,"VRJ_QTDVEI"   ,"VRJ"      ,"TOTAL PEDIDO"        )
    TRCell():New( _oSection  ,"QTDVENDA"     ,/*ALIAS*/  ,"QUANTIDADE"              , PesqPict( "SC6" , "C6_QTDVEN" )   , TamSX3("C6_QTDVEN")[1], /*lPixel*/    ,   {|| 1 } )
    TRCell():New( _oSection  ,"C6_QTDLIB"    ,"SC6"      ,"QUANT. LIBERADA"     )
    TRCell():New( _oSection  ,"STATUS"       ,/*ALIAS*/  ,"STATUS"                  ,                                   , 20                    , /*lPixel*/    ,  {|| If(!Empty(SC6->C6_NOTA),"FATURADO", "PENDENTE") } )
    TRCell():New( _oSection  ,"VRK_CHASSI"   ,"VRK"      ,"CHASSI"              ) 
    TRCell():New( _oSection  ,"C6_DATFAT"    ,"SC6"      ,"DATA FATURADO"       )
    TRCell():New( _oSection  ,"CD9_DOC"      ,"CD9"      ,"NOTA FISCAL"         )
    TRCell():New( _oSection  ,"CD9_SERIE"    ,"CD9"      ,"SERIE NF"            )
    TRCell():New( _oSection  ,"C6_XDTPVR"    ,"SC6"      ,"PREVISAO ENTREGA"    )
    TRCell():New( _oSection  ,"C6_ENTREG"    ,"SC6"      ,"DATA DE ENTREGA"     )
    TRCell():New( _oSection  ,"DIASATRASO"   ,/*ALIAS*/  ,"DIAS DE ATRASO"         ,                                 ,    3                  , /*lPixel*/ , {|| If(!Empty(SC6->C6_ENTREG),SC6->C6_ENTREG - SC6->C6_XDTPVR,0) } )
    //TRCell():New( _oSection  ,"F3_EMISSAO" ,cAliasTMP  ,"Emissão"		)
Return _oReport

/*/{Protheus.doc} ReportPrint
//Imprimir objeto TREPORT 
@author DAC Denilso
@since 06/02/2025
@version 1.0
@parametro 		
@return     
@project   	GAP338|Criar relatório comparativo Pedidos Pendentes P12 x Autoware
@type Static function
/*/
Static Function  ReportPrint(_oReport)
Local _cAliasPesq   := GetNextAlias()       As Character
Local _cWhere       := ""                   As Character
Local _cWhereCD9    := ""                   As Character
Local _nLinhas      := 0                    As Numeric
Local _aRegistro    := {}                   As Array    
Local _oSection     := _oReport:Section(1)  As Object

Begin Sequence 
    // Validar Data emissao 
    If Empty(MV_PAR02) 
       FWAlertInfo("Parametro de data emissão Até não pode ser em branco!","INFO")
       Break
    Endif
    If MV_PAR01 > MV_PAR02
       FWAlertInfo("Parametro data incial maior que data final","INFO")
       Break 
    Endif
    //Se preenchido cliente inicial tem que preencher cliente final
    If !Empty(MV_PAR03) .And. Empty(MV_PAR04) 
       FWAlertInfo("Parametro de codigo cliente Até não pode ser em branco!","INFO")
       Break 
    Endif
    If MV_PAR03 > MV_PAR04
       FWAlertInfo("Parametro cliente incial maior que cliente final","INFO")
       Break 
    Endif

    _cWhere := ""
    //Cliente
    If !Empty(MV_PAR04)
        _cWhere += CRLF + "     AND VRJ.VRJ_CODCLI BETWEEN '"+MV_PAR03+"' AND +'"+MV_PAR04+"' " 
    Endif 
	_cWhere := "%"+_cWhere+"%"

    //Verificar Status
    If MV_PAR05 == 1         //Aberto
        _cWhereCD9 += CRLF + "     AND CD9.R_E_C_N_O_ = 0 "
    ElseIf MV_PAR05 == 2     //Faturados
        _cWhereCD9 += CRLF + "     AND CD9.R_E_C_N_O_ > 0 "
    Endif  
	_cWhereCD9 := "%"+_cWhereCD9+"%"
    //, SUM(SC6.C6_QTDLIB) OVER ORDER BY C6_PEDCLI AS NQTDLIBFAT

	_oReport:SetMeter(0)
    _oReport:IncMeter()

	BeginSql Alias _cAliasPesq //Define o nome do alias temporÃ¡rio 
		SELECT  VRJ.VRJ_PEDCOM
				, VRJ.R_E_C_N_O_    AS NREGVRJ 
				, VRK.R_E_C_N_O_    AS NREGVRK
                , SA1.R_E_C_N_O_    AS NREGSA1     
                , SB1.R_E_C_N_O_    AS NREGSB1
                , SC6.R_E_C_N_O_    AS NREGSC6
                , CD9.R_E_C_N_O_    AS NREGCD9 
                , VE1.R_E_C_N_O_    AS NREGVE1
                , VV2.R_E_C_N_O_    AS NREGVV2
                , 0                 AS NQTDLIBFAT
		FROM %Table:VRJ% VRJ		
		JOIN %Table:VRK% VRK 
			ON  VRK.%notDel%
            AND VRK.VRK_FILIAL      = %xFilial:VRK%
            AND VRK.VRK_PEDIDO      = VRJ.VRJ_PEDIDO
		JOIN %Table:SA1% SA1 
			ON  SA1.%notDel%
			AND SA1.A1_FILIAL 	    = %xFilial:SA1%
			AND SA1.A1_COD    	    = VRJ.VRJ_CODCLI
            AND SA1.A1_LOJA         = VRJ.VRJ_LOJA  
		JOIN %Table:SB1% SB1 
			ON  SB1.%notDel%
			AND SB1.B1_FILIAL 	    = %xFilial:SB1%
			AND TRIM(SB1.B1_COD)    = TRIM(VRK.VRK_MODVEI)||TRIM(VRK.VRK_SEGMOD)
        LEFT JOIN %Table:SC6% SC6   
			ON  SC6.%notDel%
			AND SC6.C6_FILIAL 	    = %xFilial:SC6%
            AND SC6.C6_PRODUTO      = SB1.B1_COD
            AND SC6.C6_ITEM         = SUBSTR(VRK.VRK_ITEPED,2,2) 
            AND SC6.C6_QTDVEN       > 0
	        AND SC6.C6_BLQ          <> 'R'
            AND SC6.C6_PEDCLI       = VRJ.VRJ_PEDCOM
        LEFT JOIN %Table:CD9% CD9   
			ON  CD9.%notDel%
			AND CD9.CD9_FILIAL 	    = %xFilial:CD9%
            AND CD9.CD9_TPMOV       = 'S'
            AND CD9.CD9_SERIE       = SC6.C6_SERIE
            AND CD9.CD9_DOC         = SC6.C6_NOTA
            AND CD9.CD9_CLIFOR      = SC6.C6_CLI
            AND CD9.CD9_LOJA        = SC6.C6_LOJA
            AND CD9.CD9_CHASSI      = VRK.VRK_CHASSI
            %Exp:_cWhereCD9%
        LEFT JOIN  %Table:VE1% VE1  
            ON  VE1.%notDel%
            AND VE1.VE1_FILIAL      = %xFilial:VE1%
            AND VE1.VE1_CODMAR      = VRK.VRK_CODMAR 
        LEFT JOIN  %Table:VV2% VV2  
            ON  VV2.%notDel%
            AND VV2.VV2_FILIAL  = %xFilial:VV2%
            AND VV2.VV2_PRODUT  = SB1.B1_COD
            AND VV2.VV2_OPCION  = VRK.VRK_OPCION 
            AND VV2.VV2_CORINT  = VRK.VRK_CORINT 
            AND VV2.VV2_COREXT  = VRK.VRK_COREXT  
        LEFT JOIN %Table:VVX% VVX   
            ON  VVX.%notDel%
            AND VVX.VVX_FILIAL  = %xFilial:VVX%
            AND VVX.VVX_CODMAR  = VRK.VRK_CODMAR "
            AND VVX.VVX_SEGMOD  = VRK.VRK_SEGMOD "
		WHERE 	VRJ.%notDel%
			AND VRJ.VRJ_FILIAL  = %xFilial:VRJ%
            AND VRJ.VRJ_PEDCOM	 <> ' '
            AND	VRJ.VRJ_DATDIG  BETWEEN %Exp:DtoS(MV_PAR01)% AND %Exp:DtoS(MV_PAR02)%
            AND VRJ.VRJ_DATCAN  = ' '
            %Exp:_cWhere%            
		ORDER BY VRJ.VRJ_PEDCOM, VRJ.VRJ_PEDIDO, VRK.VRK_ITEPED, SC6.C6_ITEM 
	EndSql

	(_cAliasPesq)->(DbGotop())
    If (_cAliasPesq)->(Eof())
        FWAlertInfo("Não localizado registros para os paarametros informados","INFO")
        Break
    Endif 
	Count To _nLinhas	  //Conta quantos chassis estão disponiveis
	(_cAliasPesq)->(DbGotop())
	//_oReport:SetMeter( Contar(_cAliasPesq,"!Eof()") )

    //Carregar registros que serão posicionados
    _aRegistro := {}
    Aadd( _aRegistro,{"NREGVRJ","VRJ"})
    Aadd( _aRegistro,{"NREGVRK","VRK"})
    Aadd( _aRegistro,{"NREGSA1","SA1"})
    Aadd( _aRegistro,{"NREGSB1","SB1"})
    Aadd( _aRegistro,{"NREGSC6","SC6"})
    Aadd( _aRegistro,{"NREGCD9","CD9"})
    Aadd( _aRegistro,{"NREGVE1","VE1"})
    Aadd( _aRegistro,{"NREGVV2","VV2"})    
    
	_oSection:Init()
   	_oReport:SetMeter(_nLinhas)         // Total de Elementos da regua

    While (_cAliasPesq)->(!Eof()) .And. !_oReport:Cancel()
		_oReport:IncMeter()
        //Posixionar arquivos
        ZFATR009PL(_cAliasPesq, _aRegistro)  
        //_oSection:Cell("STATUS"):SetValue( _cStatus )
       	_oSection:PrintLine()  
		_oReport:SkipLine()
		(_cAliasPesq)->(DbSkip())
	Enddo	      
	_oSection:Finish()
  	_oReport:EndPage(.T.)            // Finaliza pagina de impressao (zeras as linhas e colunas)
End  Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil


/*/{Protheus.doc} ZFATR009PL
//Posiciona ponteiro das tabelas pre selecionadas 
@author DAC Denilso
@since 06/02/2025
@version 1.0
@parametro 		
@return     
@project   	GAP338|Criar relatório comparativo Pedidos Pendentes P12 x Autoware
@type Static function
/*/
Static Function ZFATR009PL(_cAliasPesq, _aRegistro)  //Posixionar arquivos 
Local _nPos     := 0        As Numeric 
Local _nReg     := 0        As Numeric
Local _nPosCpo  := 0        As Numeric
Local _cAlias   := ""       As Character

Default _cAliasPesq := ""
Default _aRegistro  := {}

    For _nPos := 1 To Len(_aRegistro)
        _nPosCpo := FieldPos(_aRegistro[_nPos,1])
        If _nPosCpo > 0
            _nReg   := (_cAliasPesq)->(FieldGet(_nPosCpo))
            _cAlias := _aRegistro[_nPos,2]
            If  _nReg > 0
                (_cAlias)->(DbGoto(_nReg))
            Else 
                (_cAlias)->(DbGoBottom())
                (_cAlias)->(DbSkip())  //posicionar ultimo registro para que leia zerado
            Endif
        Endif 
    Next    
Return Nil


/*/{Protheus.doc} ZFATR009LC
//Responsavel por localizar descrição da cor interna  e externa 
@author DAC Denilso
@since 06/02/2025
@version 1.0
@parametro 		
@return     _cRet
@project   	GAP338|Criar relatório comparativo Pedidos Pendentes P12 x Autoware
@type Static function
/*/
Static Function ZFATR009LC(_cCod, _cCampo)
Local _cAliasVX5   := GetNextAlias()     
Local _cRet         := "" 

Default _cCod       := ""
Default _cCampo     := ""    
Begin Sequence
    BeginSql Alias _cAliasVX5 //Define o nome do alias temporÃ¡rio 
        SELECT  VX5.VX5_DESCRI      
        FROM %Table:VX5% VX5
 		WHERE  VX5.%notDel%
			AND VX5.VX5_FILIAL  = %xFilial:VX5%
            AND VX5.VX5_CHAVE   = %Exp:_cCod% 
            AND VX5.VX5_CODIGO  = %Exp:_cCampo%
    EndSql
    If (_cAliasVX5)->(Eof())
        Break
    Endif
    _cRet := Alltrim((_cAliasVX5)->VX5_DESCRI)
End Sequence    
If Select((_cAliasVX5)) <> 0
	(_cAliasVX5)->(DbCloseArea())
	Ferase(_cAliasVX5+GetDBExtension())
Endif 
Return _cRet


/*
	oReport:SetMeter( Contar(cAliasTMP,"!Eof()") )
	// Secção 1
	oSection:Init()

    DbSelectArea((cAliasTMP))
    (cAliasTMP)->(dbGoTop())
    While (cAliasTMP)->(!EoF()) .And. !oReport:Cancel()
        cStatus := ' '
        If (cAliasTMP)->C6_QTDVEN = (cAliasTMP)->C6_QTDLIB .and. (cAliasTMP)->C6_QTDLIB > 0
           cStatus := "Em Analise"
        Endif
        If (cAliasTMP)->C6_QTDVEN <> (cAliasTMP)->C6_QTDLIB .and. (cAliasTMP)->C6_QTDLIB = 0
           cStatus := "Faturado"
        Endif
        If (cAliasTMP)->C6_QTDVEN <> (cAliasTMP)->C6_QTDLIB .and. (cAliasTMP)->C6_QTDLIB > 0
           cStatus := "Atendimento Parcial"
        Endif

        If (cAliasTMP)->C6_BLQ  = 'R'
           cStatus := "Encerrado por Residuo"
        Endif
        
        // Incrementa a mensagem na régua.
        //cStatus := alltrim((cAliasTMP)->C6_NUM) + " - " + alltrim((cAliasTMP)->C6_PEDCLI )
        oReport:IncMeter()
      
        oSection:Cell( "PED_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->C6_PEDCLI     ) )
        oSection:Cell( "PED_TOT"         ):SetValue( Alltrim(      (cAliasTMP)->C6_NUM        ) )
        oSection:Cell( "COND_PGTO"       ):SetValue( Alltrim(      (cAliasTMP)->COND_PGTO     ) )
        oSection:Cell( "DATA_PEDIDO"     ):SetValue( Alltrim(      (cAliasTMP)->EMISSAO       ) )
        oSection:Cell( "HORA_PEDIDO"     ):SetValue( Alltrim(      (cAliasTMP)->C5_XHREMIS    ) )  
        oSection:Cell( "MARCA"           ):SetValue( Alltrim(      (cAliasTMP)->C6_XDESMAR    ) )     
        oSection:Cell( "USUARIO"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XUSUPVR     ) ) 
        oSection:Cell( "CGC_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_CGC        ) )
        oSection:Cell( "COD_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_COD        ) )
        oSection:Cell( "NOME_CLI"        ):SetValue( Alltrim(      (cAliasTMP)->A1_NOME       ) )
        oSection:Cell( "CID_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_MUN        ) )  
        oSection:Cell( "EST_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_EST    ) )     
        oSection:Cell( "COD_PROD"        ):SetValue( Alltrim(      (cAliasTMP)->C6_PRODUTO    ) )  
        oSection:Cell( "DES_PROD"        ):SetValue( Alltrim(      (cAliasTMP)->C6_DESCRI     ) )     
        oSection:Cell( "MOD_VEI"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XMODVEI    ) )
        oSection:Cell( "DES_SEG"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XDESSEG    ) )
        oSection:Cell( "FAB_MOD"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XFABMOD    ) )
        oSection:Cell( "ANO_MOD"         ):SetValue( Alltrim(      (cAliasTMP)->C6_ANOMOD     ) )
        oSection:Cell( "COR_INT"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XCORINT    ) )  
        oSection:Cell( "COR_INTD"        ):SetValue( Alltrim(      (cAliasTMP)->DESCCORINT    ) )     
 
        oSection:Cell( "COR_EXT"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XCOREXT    ) )     
        oSection:Cell( "COR_EXTD"        ):SetValue( Alltrim(      (cAliasTMP)->DESCCOREXT    ) )   
        oSection:Cell( "QUANTIDADE"      ):SetValue(               (cAliasTMP)->C6_QTDVEN     )   
        oSection:Cell( "QUANT_LIBERADA"  ):SetValue(               (cAliasTMP)->C6_QTDLIB     )   

        oSection:Cell( "STATUS"          ):SetValue(               cStatus    )   

        oSection:Cell( "CHASSI"          ):SetValue( Alltrim(      (cAliasTMP)->C6_CHASSI     ) ) 
 
        oSection:Cell( "DATA_FAT"        ):SetValue( Alltrim(      (cAliasTMP)->C6_DATFAT     ) )  

        oSection:Cell( "NOTA"            ):SetValue( Alltrim(      (cAliasTMP)->C6_NOTA       ) )     
        oSection:Cell( "SERIE"           ):SetValue( Alltrim(      (cAliasTMP)->C6_SERIE      ) ) 
        oSection:Cell( "PREVISAO"        ):SetValue( Alltrim(      (cAliasTMP)->C6_XDTPVR     ) ) 
        oSection:Cell( "ENTREGA"         ):SetValue( Alltrim(      (cAliasTMP)->C6_ENTREG     ) )  
        oSection:Cell( "ATRASO"          ):SetValue( (             (cAliasTMP)->C6_ATRASO     ) ) 

        oSection:PrintLine()	

	    (cAliasTMP)->(dbSkip() )
	
	EndDo               
	oSection:Finish()	           

Return



//----------------------------------------------------------
Static Function zTmpQry()
    Local cQuery    := ""

	If Select( cAliasTMP ) > 0
		(cAliasTMP)->(DbCloseArea())
	EndIf

    cQuery := " "
    cQuery += CRLF + " SELECT SC6.C6_NUM,SC6.C6_ITEM, SC6.C6_PEDCLI , SC5.C5_CONDPAG, SE4.E4_DESCRI AS COND_PGTO , SC6.C6_XDESMAR,"
    cQuery += CRLF + " SUBSTR(C5_EMISSAO,7,2)||'/'||SUBSTR(C5_EMISSAO,5,2)||'/'||SUBSTR(C5_EMISSAO,1,4) AS EMISSAO, C5_XHREMIS ,  "
    cQuery += CRLF + " SA1.A1_COD, SA1.A1_NOME, SA1.A1_CGC, SA1.A1_MUN, SA1.A1_EST , SA1.A1_CGC, SC6.C6_XUSUPVR , "
    cQuery += CRLF + " SUBSTR(C6_DATFAT,7,2)||'/'||SUBSTR(C6_DATFAT,5,2)||'/'||SUBSTR(C6_DATFAT,1,4) AS C6_DATFAT, "
    cQuery += CRLF + " C6_SERIE , C6_NOTA, "
    cQuery += CRLF + " SC6.C6_PRODUTO , SC6.C6_DESCRI , SC6.C6_XMODVEI , SC6.C6_XDESSEG , SC6.C6_XFABMOD, SC6.C6_XCORINT, SC6.C6_XCOREXT, SC6.C6_CHASSI , "
    cQuery += CRLF + " SUBSTR(SC6.C6_XFABMOD,5,4) AS C6_ANOMOD , 
    cQuery += CRLF + " SUBSTR(C6_XDTPVR,7,2)||'/'||SUBSTR(C6_XDTPVR,5,2)||'/'||SUBSTR(C6_XDTPVR,1,4) AS C6_XDTPVR, "
    cQuery += CRLF + " SUBSTR(C6_ENTREG,7,2)||'/'||SUBSTR(C6_ENTREG,5,2)||'/'||SUBSTR(C6_ENTREG,1,4) AS  C6_ENTREG , " 
    cQuery += CRLF + " COALESCE( TRUNC(SC6.C6_ENTREG - SC6.C6_XDTPVR), 0 ) AS C6_ATRASO , SC6.C6_XCODPVR, C6_QTDVEN, C6_QTDLIB, C6_BLQ, "
    cQuery += CRLF + " SUBSTR( VX5EXT.VX5_DESCRI  ,1, 20 ) DESCCOREXT , "
	cQuery += CRLF + " SUBSTR( VX5INT.VX5_DESCRI  ,1, 20 ) DESCCORINT "

    cQuery += CRLF + " 			FROM " + RetSQLName( 'SC6' ) + " SC6"

    cQuery += CRLF + "INNER JOIN " + RetSQLName( 'SC5' ) + " SC5"
    cQuery += CRLF + "		ON  SC5.C5_FILIAL = SC6.C6_FILIAL "
    cQuery += CRLF + "		AND SC5.C5_NUM    = SC6.C6_NUM "
    cQuery += CRLF + "		AND SC5.D_E_L_E_T_ = ' ' "

    cQuery += CRLF + "LEFT JOIN " + RetSQLName( 'SE4' ) + " SE4"
    cQuery += CRLF + "		ON SE4.E4_CODIGO = SC5.C5_CONDPAG"
    cQuery += CRLF + "		AND	SE4.D_E_L_E_T_ = ' '"

    cQuery += CRLF + "INNER JOIN " + RetSQLName( 'SA1' ) + " SA1"
    cQuery += CRLF + "		ON  SA1.A1_COD = SC5.C5_CLIENTE "
    cQuery += CRLF + "      AND SA1.A1_LOJA = SC5.C5_LOJACLI "
    cQuery += CRLF + "		AND SA1.D_E_L_E_T_ = ' ' "

    cQuery +=	CRLF +	" LEFT JOIN " + RetSqlName("VX5") + " VX5INT ON VX5INT.VX5_FILIAL = '" + xFilial("VX5") + "' AND VX5INT.VX5_CHAVE = '066' AND VX5INT.VX5_CODIGO = SC6.C6_XCORINT AND VX5INT.D_E_L_E_T_ = ' ' " 
	cQuery +=	CRLF +	" LEFT JOIN " + RetSqlName("VX5") + " VX5EXT ON VX5EXT.VX5_FILIAL = '" + xFilial("VX5") + "' AND VX5EXT.VX5_CHAVE = '067' AND VX5EXT.VX5_CODIGO = SC6.C6_XCOREXT AND VX5EXT.D_E_L_E_T_ = ' ' " 

    cQuery += CRLF + " 	WHERE   SC6.D_E_L_E_T_ = ' '"
    cQuery += CRLF + "              AND SC6.C6_NUM     BETWEEN '" + MV_PAR01 +  "' AND '" + MV_PAR02 +"'"
    cQuery += CRLF + "              AND SC6.C6_NOTA    BETWEEN '" + MV_PAR03 +  "' AND '" + MV_PAR04 +"'"
    cQuery += CRLF + "              AND SC6.C6_SERIE   BETWEEN '" + MV_PAR05 +  "' AND '" + MV_PAR06 +"'"
    cQuery += CRLF + "              AND SC5.C5_CLIENTE BETWEEN '" + MV_PAR07 +  "' AND '" + MV_PAR08 +"'"
    cQuery += CRLF + "              AND SC5.C5_EMISSAO BETWEEN '" + dtos(MV_PAR09) +  "' AND '" + dtos(MV_PAR10) +"'"
    if MV_PAR11 = 1 //Pedidos em aberto
       cQuery += CRLF + "           AND SC6.C6_NOTA = ' ' "
    ElseIf MV_PAR11 = 2 //Pedidos Fatuados
            cQuery += CRLF + "           AND SC6.C6_NOTA <> ' ' "
    Endif
    cQuery += CRLF + " 			ORDER BY SC6.C6_NUM , SC6.C6_ITEM"

    // Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTMP, .T., .T. )

Return
*/
