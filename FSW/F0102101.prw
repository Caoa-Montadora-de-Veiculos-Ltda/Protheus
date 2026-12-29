//Bibliotecas
#Include "Protheus.ch"
#Include "TopConn.ch"
#Include "RPTDef.ch"
#Include "FWPrintSetup.ch"

//Alinhamentos
#Define PAD_LEFT    0
#Define PAD_RIGHT   1
#Define PAD_CENTER  2

//Cores
#Define COR_CINZA   RGB(069, 189, 155)
#Define COR_PRETO   RGB(000, 028, 053)

//Colunas
#Define COL_01   0010
#Define COL_02   0060   //ID27_2
#Define COL_03   0080
#Define COL_04   0230
#Define COL_05   0280
#Define COL_06   0330
#Define COL_07   0400
#Define COL_08   0470
#Define COL_09   0590
#Define COL_10   0640
#Define COL_11   0690
#Define COL_12   0760
#Define COL_13   0790
#Define COL_14   0830
#Define COL_15   0895
#Define COL_16   1105

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0102101
Função para carregar as informações da Consulta do Cliente e gerar PDF e Enviar E-mail
@author Wanderley M Silva
@since 07/04/2025
@version 1.0
@type function
@see ZFJOB001
/*/

User Function F0102101(cForn,cLoja,dDtbaixa,lGeraPDF)

	Local aArea  := GetArea()

	//Se for execução automática, não mostra pergunta, executa direto
	//Processa({|| fMontaRel(cForn,cLoja,dDtbaixa)}, "Processando...")
	fMontaRel(cForn,cLoja,dDtbaixa,lGeraPDF)

	RestArea(aArea)
Return

/*---------------------------------------------------------------------*
 | Func:  fMontaRel                                                    |
 | Desc:  Função que monta o relatório                                 |
 *---------------------------------------------------------------------*/
 
Static Function fMontaRel(cForn,cLojFor,dDtbaixa,lGeraPDF)
    Local cCaminho    := ""
    Local cCaminhoSrv := SuperGetMV( "CMV_FIN001" ,,"\temp\")  //Local de armazenamento do arquivo
    Local cArquivo    := ""
    Local cQuery      := ""
    Local nAtual      := 0
    Local nTotal      := 0
    //Variáveis para disparo de e-Mail
    Local cPara       := ""
    Local cAssunto    := ""
    Local cCorpo      := ""
    Local aAnexos     := {}
    Local cAliasTemp  := GetNextAlias()

    Local cFornecedor := cForn //"000006"
    Local cLoja       := cLojFor // "01"
    Local cObsMail    := ''
    Local _lJob := If( IsBlind(),.T.,.F.)


    //Linhas e colunas
    Private nLinAtu   := 000
    Private nTamLin   := 010
    Private nLinFin   := 820
    Private nColIni   := 010
    Private nColFin   := 1160 //ID27
    Private nColMeio  := (nColFin-nColIni)/2
    //Objeto de Impressão
    Private oPrintPvt
    //Variáveis auxiliares
    Private dDataGer  := Date()
    Private cHoraGer  := Time()
    Private nPagAtu   := 1
    Private cNomeUsr  := UsrRetName(RetCodUsr())
    // Totalizadores
    Private nTotalBruto    := 0
    Private nTotalImpostos := 0
    Private nTotLiq  := 0
    Private cNomeFor := ''
    Private dDataSel    := dDtbaixa //"20250402"

    //Fontes
    
    Private cNomeFont := "Courie New"
    Private oFontDet  := TFont():New(cNomeFont, , -09, , .F., 5, .T., 5, .T., .F.)
    Private oFontDetN := TFont():New(cNomeFont, , -09, , .T., 5, .T., 5, .T., .F.)
    Private oFontRod  := TFont():New(cNomeFont, , -08, , .F., 5, .T., 5, .T., .F.)
    Private oFontTit  := TFont():New(cNomeFont, , -16, , .T., 5, .T., 5, .T., .F.)


	If Select(cAliasTemp) > 0
		(cAliasTemp)->(DbCloseArea())
	EndIf


    //Define o caminho dentro da protheus data e o nome do arquivo
    //cCaminho := SuperGetMV( "CMV_FIN001" ,,"\temp\")  //Local de armazenamento do arquivo
    //Se não existir a pasta na Protheus Data, cria ela
    //    If ! ExistDir(cCaminho)
    //        MakeDir(cCaminho)
    //    EndIf

    cCaminho  := GetTempPath()+"totvsprinter\"
    cArquivo  := "Informativo_CAOA_"+cForn+"_"+cLoja+"_"+DTOS(dDtbaixa)+".PDF"
 
     //Se for via JOB, muda as parametrizações
    If !lGeraPDF
        //Cria o objeto FWMSPrinter
        //cCaminho  := SuperGetMV( "CMV_FIN001" ,,"\temp\")  //Local de armazenamento do arquivo
        oPrintPvt := FWMSPrinter():New(cArquivo, IMP_PDF,.F.,,.T.,,@oPrintPvt,,.T.,,,.F.)
    Else
        //Criando o objeto do FMSPrinter
        oPrintPvt := FWMSPrinter():New(cArquivo, IMP_PDF,.F.,,.T.,,@oPrintPvt,,.F.,,,.F.)
    EndIf
     
    //Setando os atributos necessários do relatório
    oPrintPvt:SetResolution(72)
    oPrintPvt:SetLandscape()    //ID27
    oPrintPvt:SetPaperSize(8)   //ID27
    oPrintPvt:SetMargin(60, 60, 60, 60)
        
    //Montando a consulta
    cQuery := ""
    cQuery += " SELECT DISTINCT " 
    cQuery += "     SE2.E2_FILIAL, " 
    cQuery += "     SE2.E2_NUM, " 
    cQuery += "     SE2.E2_PARCELA, " 
    cQuery += "     SE2.E2_NOMFOR, " 
    cQuery += "     SE2.E2_EMISSAO, " 
    cQuery += "     SE2.E2_VENCTO, " 
    cQuery += "     SE2.E2_VALLIQ, " 
    cQuery += "     (SE2.E2_ISS + SE2.E2_IRRF + SE2.E2_INSS + SE2.E2_COFINS + SE2.E2_PIS + SE2.E2_CSLL) AS E2_IMPOSTOS, " 

    cQuery += "     E5_AUTBCO, "
    cQuery += "     EA_AGEDEP, EA_NUMCON, "
    cQuery += "     A2_CGC,A2_BANCO, "
    cQuery += "     TRIM(A2_AGENCIA)||'-'||A2_DVAGE AS AGENDIG, " 
    cQuery += "     TRIM(A2_NUMCON)||'-'||A2_DVCTA AS CONTADIG, " 
    cQuery += "     E2_LINDIG, E2_VALLIQ, E2_IDCNAB, " 

    cQuery += "     SE2.R_E_C_N_O_ AS E2_RECNO" 
    cQuery += " FROM " + RetSQLName("SE2") + " SE2 " 
    cQuery += " INNER JOIN " + RetSQLName("SE5") + " SE5 " 
    cQuery += "     ON SE5.E5_FILIAL   = SE2.E2_FILIAL "   // Filial 
    cQuery += "    AND SE5.E5_NUMERO   = SE2.E2_NUM "       // Número do documento 
    cQuery += "    AND SE5.E5_PREFIXO  = SE2.E2_PREFIXO " 
    cQuery += "    AND SE5.E5_NATUREZ  = SE2.E2_NATUREZ " 
    cQuery += "    AND SE5.E5_PARCELA  = SE2.E2_PARCELA " 
    cQuery += "    AND SE5.E5_TIPO     = SE2.E2_TIPO " 
    cQuery += "    AND SE5.E5_CLIFOR   = SE2.E2_FORNECE "   // Código do fornecedor 
    cQuery += "    AND SE5.E5_LOJA     = SE2.E2_LOJA "      // Loja do fornecedor 
    cQuery += "    AND SE5.D_E_L_E_T_  = ' ' " 
    cQuery += "    AND SE5.E5_DATA     = '" + dToS(dDataSel) + "' "         // Filtro data 
 
    cQuery += " LEFT JOIN " + RetSQLName("SEA") + " SEA " 
    cQuery += "     ON SEA.EA_FILIAL   = '"+FWxFilial("SEA")+"' "   // Filial 
    cQuery += "     AND SEA.EA_NUMBOR  = SE2.E2_NUMBOR "       // Número do Bordero 
    cQuery += "     AND SEA.D_E_L_E_T_ = ' ' "
 
    cQuery += " INNER JOIN " + RetSqlName("SA2") + " SA2 "
    cQuery += "     ON SA2.A2_FILIAL = '" + FWxFilial("SA2") + "' "
    cQuery += "     AND SA2.A2_COD = SE2.E2_FORNECE AND SA2.A2_LOJA = SE2.E2_LOJA "
    cQuery += "     AND SA2.D_E_L_E_T_ = ' ' "

    cQuery += " WHERE SE2.E2_FORNECE = '" + cFornecedor + "' "   // Filtro fornecedor 
    cQuery += "   AND SE2.E2_LOJA    = '" + cLoja + "' "         // Filtro loja 
    cQuery += "   AND SE2.D_E_L_E_T_  = ' ' "              // Registros não deletados 

	cQuery := ChangeQuery(cQuery)
	DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQuery),cAliasTemp,.F.,.T.)
     
    //Conta o total de registros, seta o tamanho da régua, e volta pro topo
    nTotal  := 0
    nTotLiq := 0
    (cAliasTemp)->(DbGoTop())
    
    cNomeFor := Alltrim(Posicione("SA2",1,xFilial("SA2")+cFornecedor+cLoja,"A2_NOME"))
    cPara    := Lower(Alltrim(Posicione("SA2",1,xFilial("SA2")+cFornecedor+cLoja,"A2_XEMAIWF")))
    
    If Empty(cPara)
        cPara := Lower(Alltrim(Posicione("SA2",1,xFilial("SA2")+cFornecedor+cLoja,"A2_EMAIL")))
    EndIf

    If Empty(cPara) .and. !lGeraPDF
        IF _lJob
            FWLogMsg("WARN", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "Email para o Forcecedor:"+Alltrim(cFornecedor)+" Lj:"+cLoja+" não cadastrado...", /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
        Else
            FWAlertWarning("Email para o Forcecedor:"+Alltrim(cFornecedor)+" Lj:"+cLoja+" não cadastrado..." ,"ZFJOB001")
        EndIf
        Return(Nil)
    EndIf

    While !(cAliasTemp)->(Eof())
        nTotal++
        nTotLiq  += (cAliasTemp)->E2_VALLIQ
        (cAliasTemp)->(DbSkip())
    EndDo    

    //Imprime o cabeçalho
    fImpCab()

    ProcRegua(nTotal)
    
    (cAliasTemp)->(DbGoTop())
    nAtual := 0
     
    //Enquanto houver registros
    While ! (cAliasTemp)->(EoF())
        nAtual++
        IncProc("Imprimindo grupo " + (cAliasTemp)->E2_NUM + " (" + cValToChar(nAtual) + " de " + cValToChar(nTotal) + ")...")
         
        //Se a linha atual mais o espaço que será utilizado forem maior que a linha final, imprime rodapé e cabeçalho
        If nLinAtu + nTamLin > nLinFin
            fImpRod()
            fImpCab()
        EndIf
         
        //Imprimindo a linha atual
        oPrintPvt:SayAlign(nLinAtu, COL_01, (cAliasTemp)->E2_NUM     , oFontDet, 0050, nTamLin, COR_PRETO, PAD_LEFT , 0)
        oPrintPvt:SayAlign(nLinAtu, COL_02, (cAliasTemp)->E2_PARCELA , oFontDet, 0020, nTamLin, COR_PRETO, PAD_LEFT , 0)    //ID27_2
        oPrintPvt:SayAlign(nLinAtu, COL_03, Left((cAliasTemp)->E2_NOMFOR,35)  , oFontDet, 0180, nTamLin, COR_PRETO, PAD_LEFT , 0)
        oPrintPvt:SayAlign(nLinAtu, COL_04, sSTOC((cAliasTemp)->E2_EMISSAO) , oFontDet, 0050, nTamLin, COR_PRETO, PAD_LEFT , 0)
        oPrintPvt:SayAlign(nLinAtu, COL_05, sSTOC((cAliasTemp)->E2_VENCTO)  , oFontDet, 0050, nTamLin, COR_PRETO, PAD_LEFT , 0)
        oPrintPvt:SayAlign(nLinAtu, COL_06, Transform(((cAliasTemp)->E2_VALLIQ+(cAliasTemp)->E2_IMPOSTOS), "@E 999,999,999.99")   , oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_07, Transform((cAliasTemp)->E2_IMPOSTOS, "@E 999,999,999.99"), oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)

        //ID27
        oPrintPvt:SayAlign(nLinAtu, COL_08, Iif(!Empty((cAliasTemp)->E2_IDCNAB), (cAliasTemp)->E5_AUTBCO,""), oFontDet, 0200, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_09, (cAliasTemp)->EA_AGEDEP, oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_10, (cAliasTemp)->EA_NUMCON, oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_11, (cAliasTemp)->A2_CGC, oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_12, Iif(!Empty((cAliasTemp)->E2_IDCNAB),(cAliasTemp)->A2_BANCO,""), oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_13, Iif(!Empty((cAliasTemp)->E2_IDCNAB),(cAliasTemp)->AGENDIG,""), oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_14, Iif(!Empty((cAliasTemp)->E2_IDCNAB),(cAliasTemp)->CONTADIG,""), oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_15, Iif(!Empty((cAliasTemp)->E2_IDCNAB),left( (cAliasTemp)->E2_LINDIG,48),""), oFontDet, 0300, nTamLin, COR_PRETO, PAD_LEFT, 0)
        oPrintPvt:SayAlign(nLinAtu, COL_16, Transform(Iif(!Empty((cAliasTemp)->E2_IDCNAB),(cAliasTemp)->E2_VALLIQ,0), "@E 999,999,999.99"), oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)

        nLinAtu += nTamLin

        nTotalBruto    += (cAliasTemp)->E2_VALLIQ + (cAliasTemp)->E2_IMPOSTOS
        nTotalImpostos += (cAliasTemp)->E2_IMPOSTOS

        (cAliasTemp)->(DbSkip())
    EndDo
    oPrintPvt:Line(nLinAtu, nColIni, nLinAtu, nColFin, COR_CINZA)
    nLinAtu += nTamLin
    oPrintPvt:SayAlign(nLinAtu, COL_06, Transform(nTotalBruto, "@E 999,999,999.99")   , oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinAtu, COL_07, Transform(nTotalImpostos, "@E 999,999,999.99"), oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)

    nLinAtu += nTamLin
    oPrintPvt:Line(nLinAtu, nColIni, nLinAtu, nColFin, COR_CINZA)
    nLinAtu += nTamLin

    oPrintPvt:SayAlign(nLinAtu, COL_03, "TOTAL BRUTO....................: "         , oFontDetN, 0300, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinAtu, COL_04, Transform(nTotalBruto, "@E 999,999,999.99") , oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    nLinAtu += nTamLin
    oPrintPvt:SayAlign(nLinAtu, COL_03, "TOTAL DE IMPOSTOS (ABATIMENTOS): "            , oFontDetN, 0300, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinAtu, COL_04, Transform(nTotalImpostos, "@E 999,999,999.99") , oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    nLinAtu += nTamLin
    oPrintPvt:SayAlign(nLinAtu, COL_03, "TOTAL LIQUIDO (PAGO)...........: "             , oFontDetN, 0300, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinAtu, COL_04, Transform(nTotLiq, "@E 999,999,999.99")   , oFontDet, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)



    //Se ainda tiver linhas sobrando na página, imprime o rodapé final
    If nLinAtu <= nLinFin
        fImpRod()
    EndIf
     
    //Se for via job, imprime o arquivo para gerar corretamente o pdf
    If !lGeraPDF
        oPrintPvt:Print()
         
        //Atenção! - é necessário baixar a função zEnvMail() - disponível em https://terminaldeinformacao.com/2017/10/17/funcao-dispara-e-mail-varios-anexos-em-advpl/
        cAssunto := "INFORMATIVO DE PAGAMENTO CAOA – REFERENTE AO DIA:   " +  dtoc(dDataSel)
        
        cCorpo := "Olá, parceiro de negócios CAOA <br>"
    	cCorpo += "<br>"
        cCorpo += cNomeFor + "<br>"
    	cCorpo += "<br>"
	    cCorpo += "Em anexo, informativo de pagamentos CAOA, realizado em: " + DToC(dDataSel) + "<br>"
	    cCorpo += "<br>"
	    cCorpo += "<br>"
	    cCorpo += "Atenciosamente"
   	    cCorpo += "<br>"
   	    cCorpo += "Setor Financeito - CAOA"
        cCorpo += "<br>"
        cCorpo += "<br>"

		cObsMail := "Fornecedor: " + cForn +" - Loja: "+ cLoja + " - "+ cNomeFor + CRLF
        cObsMail += "Envio da posição de Pagamento:   " + dtoc(date())

        __CopyFile( cCaminho + cArquivo, cCaminhoSrv + cArquivo)

        aAdd(aAnexos, cCaminhoSrv + cArquivo)
               	
        //   	  (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina ,	Observação	, cReplyTo	)
        U_ZGENMAIL( cPara,"",cAssunto,cCorpo,aAnexos,!_lJob,.F.,,cObsMail )  

        FErase(cCaminho + cArquivo)
        FErase(cCaminhoSrv + cArquivo)

        SA2->(DBSetOrder(1))
        If SA2->(dbSeek(xFilial("SA2")+cFornecedor+cLoja))
            RecLock("SA2",.F.)
            SA2->A2_XWFENVI := dDataSel
            SA2->( MsUnlock() )
        EndIf

        (cAliasTemp)->(DbGoTop())

        While !(cAliasTemp)->(Eof())
            SE2->(DBGoTo((cAliasTemp)->E2_RECNO))
            RecLock("SE2",.F.)
            
            If Empty(SE2->E2_X1ENVWF)
                SE2->E2_X1ENVWF := dDataSel
            Else
                SE2->E2_X2ENVWF := dDataSel
            EndIf

            SE2->( MsUnlock() )
            (cAliasTemp)->(DbSkip())
        EndDo 

    //Se for via manual, mostra o relatório
    Else
        oPrintPvt:Print()
        //oPrintPvt:Preview()
    EndIf
    (cAliasTemp)->(DbCloseArea())
Return(Nil)
 
/*---------------------------------------------------------------------*
 | Func:  fImpCab                                                      |
 | Desc:  Função que imprime o cabeçalho                               |
 *---------------------------------------------------------------------*/
 
Static Function fImpCab()
    Local cTexto   := ""
    Local nLinCab  := 030
    Local _cLogo := '\system\_lgmid.bmp'

    //Iniciando Página
    oPrintPvt:StartPage()
     
    //Cabeçalho

    oPrintPvt:SayBitmap(nLinCab+10, 0010, _cLogo, 0040, 0011) // Logotipo

    cTexto := "INFORMATIVO DE PAGAMENTO CAOA"
    oPrintPvt:Line(nLinCab, nColIni, nLinCab, nColFin, COR_PRETO)

    oPrintPvt:SayAlign(nLinCab, nColMeio - 120, cTexto, oFontTit, 240, 20, COR_CINZA, PAD_CENTER, 0)
    nLinCab += nTamLin
    nLinCab += nTamLin
    oPrintPvt:SayAlign(nLinCab, COL_01, "Empresa pagadora........: ", oFontDetN, 0150, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_03+60, "MONTADORA DE VEICULOS ANAPOLIS", oFontDet, 0200, nTamLin, COR_PRETO, PAD_LEFT, 0)
    nLinCab += nTamLin
    oPrintPvt:SayAlign(nLinCab, COL_01, "Data do pagamento.......: " , oFontDetN, 0150, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_03+60, DTOC(dDataSel), oFontDet, 0080, nTamLin, COR_PRETO, PAD_LEFT, 0)
    nLinCab += nTamLin
    oPrintPvt:SayAlign(nLinCab, COL_01, "Valor total do pagamento: " , oFontDetN, 0150, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_03+60, Transform(nTotLiq, "@E 999,999.99"), oFontDet, 0050, nTamLin, COR_PRETO, PAD_LEFT, 0)
    nLinCab += nTamLin
    oPrintPvt:SayAlign(nLinCab, COL_01, "Nome do fornecedor......: ", oFontDetN, 0150, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_03+60, cNomeFor                 , oFontDet, 0200, nTamLin, COR_PRETO, PAD_LEFT, 0)

    //Linha Separatória
    nLinCab += (nTamLin * 2)
    oPrintPvt:Line(nLinCab, nColIni, nLinCab, nColFin, COR_CINZA)
     
    //Cabeçalho das colunas
    nLinCab += nTamLin
    oPrintPvt:SayAlign(nLinCab, COL_01, "Num Titulo/Parc"       , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_03, "Nome do Fornecedor"    , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_04, "Emissao"               , oFontDetN, 0050, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_05, "Vencimento"            , oFontDetN, 0050, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_06, "Valor Titulo"          , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_07, "(-) Impostos"          , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_08, "Autenticação Bancária" , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_09, "Ag. Pgto"              , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_10, "Cta. Pgto"             , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_11, "Cnpj Fornecedor"       , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_12, "Banco"                 , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_13, "Agencia"               , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_14, "Conta"                 , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_15, "Linha Digitavel"       , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    oPrintPvt:SayAlign(nLinCab, COL_16, "Vlr.Liq.Baixa"         , oFontDetN, 0100, nTamLin, COR_PRETO, PAD_LEFT, 0)
    nLinCab += nTamLin
     
    //Atualizando a linha inicial do relatório
    nLinAtu := nLinCab + 3
Return
 
/*---------------------------------------------------------------------*
 | Func:  fImpRod                                                      |
 | Desc:  Função que imprime o rodapé                                  |
 *---------------------------------------------------------------------*/
 
Static Function fImpRod()
    Local nLinRod   := nLinFin + nTamLin
    Local cTextoEsq := ''
    Local cTextoDir := ''
 
    //Linha Separatória
    oPrintPvt:Line(nLinRod, nColIni, nLinRod, nColFin, COR_CINZA)
    nLinRod += nTamLin

    //Dados da Esquerda e Direita
    cTextoEsq := dToC(dDataGer) + "    " + cHoraGer + "    " + FunName() + "    " + cNomeUsr
    cTextoDir := "Página " + cValToChar(nPagAtu)

    //Imprimindo os textos
    oPrintPvt:SayAlign(nLinRod, nColIni,    cTextoEsq, oFontRod, 200, 05, COR_CINZA, PAD_LEFT,  0)
    oPrintPvt:SayAlign(nLinRod, nColFin-40, cTextoDir, oFontRod, 040, 05, COR_CINZA, PAD_RIGHT, 0)
     
    //Finalizando a página e somando mais um
    oPrintPvt:EndPage()
    nPagAtu++
Return

/*/{Protheus.doc} sSTOC
    Converte data no formato 'yyyymmdd' para 'dd/mm/yyyy'.
@type function
@version 1.0
@author Wanderley Silva
@since 01/04/2025
@return character - Data formatada
@param cData, character, Data no formato 'yyyymmdd'
*/

static function sSTOC(cData)

	local cFormatada := ""

	if Len(AllTrim(cData)) == 8
		cFormatada := SubStr(cData,7,2) + "/" + SubStr(cData,5,2) + "/" + SubStr(cData,1,4)
	endif

return cFormatada

/*
User Function DBG_F0102101()

	RpcSetType(2)
	RpcSetEnv("01","2010022001")

	U_F0102101('004661','01',STOD('20260518'), .F.)
Return Nil*/


