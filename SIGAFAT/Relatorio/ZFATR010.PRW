#INCLUDE "Topconn.ch"
#INCLUDE "Totvs.ch"
#INCLUDE "Parmtype.ch"
#INCLUDE "Protheus.ch"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} ZFATR010
Relatório de Verificação/Divergência - CKOCOL x Notas de Entrada
@author     A.Carlos / Ajustado
@since      04/08/2025
@version    12.1.2210 ou superior
@type       User Function
@return     Nil  
/*/
User Function ZFATR010()
    Local oProcess
    Local _aPergs   := {}
    Local _aRet     := {}
    Local dDataDe   := FirstDate(dDataBase)
    Local dDataAte  := dDataBase

    aAdd(_aPergs, {1, "Emissão De" , dDataDe , "", "", "", "", 80, .F.})
    aAdd(_aPergs, {1, "Emissão Até", dDataAte, "", "", "", "", 80, .F.})

    If ParamBox(_aPergs, "Filtro de Emissão para Exportação Excel", @_aRet)
        // Instancia o objeto passando o bloco de código principal
        oProcess := MsNewProcess():New({|lEnd| ImpExcel(@lEnd, oProcess)}, "Aguarde", "Gerando relatório...", .T.)
        // Ativa a tela de processamento
        oProcess:Activate()
     EndIf

Return Nil


/*/{Protheus.doc} ImpExcel
Gera o arquivo Excel utilizando FWMSEXCEL
/*/
Static Function ImpExcel(lEnd, oProcess)
    Local cAliasQry    := GetNextAlias()
    Local cQuery       := ""
    Local _cDir        := ""
    Local _dEmis       := ""
    Local _cCHAVENF    := ""
    Local _cItemcta    := ""
    Local _cDocent     := ""
    Local _cCFOP       := ""
    Local _cDescri     := ""
    Local _cTexto      := ""
    Local _cArqXML     := ""
    Local _oFwExcel 
    Local cWorkSheet   := "Divergencias_CKO"
    Local cTable       := "Relatorio CKOCOL"
    Local _cNomeArqXML := "Relatorio_CKOCOL_" + DToS(Date()) + "_" + StrTran(Time(), ":", "") + ".xls"
    Local _cType 	   := OemToAnsi("Todos") + "(*.*) |*.*|"
    Local _cEpecie     := ""
    Local _cNf         := ""
    oProcess:SetRegua1(100)
    // Configuração do Excel
    _oFwExcel := FWMSEXCELEX():New()
	_oFwExcel:AddworkSheet(cWorkSheet)
	_oFwExcel:AddTable( cWorkSheet , cTable )

    // Definição das colunas da Planilha (Nome, Alinhamento: 1=Esq, 2=Dir, 3=Centro, Tipo: 1=Texto, 2=Num, 3=Data)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "NF",             1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "SERIE",          1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "ESPECIE",        1, 1)
    //_oFwExcel:AddColumn(cWorkSheet, cTable, "ITEM",         1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "TIPO_NF",        1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "ITEM_CTA",       1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "COD_FORN",       1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "LOJA_FORN",      1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "DATA_EMISSAO",   3, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "DIAS_EM_ABERTO", 3, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "CNPJ_FORN",      1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "NOME_FORNECEDOR",1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "CHAVE_NF",       1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "DOC_ENT",        1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "ESTADO",         3, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "VALOR",          2, 2)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "CFOP",           1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "DESCRICAO",      1, 1)
    _oFwExcel:AddColumn(cWorkSheet, cTable, "TEXTO",          1, 1)

    // Montagem da Query ANSI SQL
    cQuery := " SELECT DISTINCT " + CRLF
    cQuery += "     CKO.CKO_DOC       AS NF, " + CRLF
    cQuery += "     CKO.CKO_SERIE     AS SER_NF, " + CRLF
    cQuery += "     CKO.CKO_CODEDI    AS ESPECIE, " + CRLF
    cQuery += "     SDS.DS_DOC        AS NF_SDS, " + CRLF
    cQuery += "     SDS.DS_SERIE      AS SER_SDS, " + CRLF
    //cQuery += "     SDT.DT_ITEM       AS ITEM,   " + CRLF
    cQuery += "     SDS.DS_TIPO       AS TIPO_NF, " + CRLF
    cQuery += "     SD1.D1_ITEMCTA    AS ITEMCTA, " + CRLF
    cQuery += "     SDS.DS_FORNEC     AS COD_FORN, " + CRLF
    cQuery += "     SDS.DS_LOJA       AS LOJA_FORN, " + CRLF
    cQuery += "     SDS.DS_EMISSA     AS DATA_EMISSAO, " + CRLF
    cQuery += "     TRUNC(SYSDATE) - TO_DATE(SDS.DS_EMISSA,'YYYYMMDD') AS DIAS," + CRLF
    cQuery += "     SA2.A2_NOME       AS NOME_FORNECEDOR, " + CRLF
    cQuery += "     SDS.DS_CNPJ       AS CNPJ_FORN, " + CRLF
    cQuery += "     SDS.DS_CHAVENF    AS CHAVE_NF, " + CRLF
    cQuery += "     SF1.F1_DOC        AS DOC_ENT, " + CRLF
    cQuery += "     SDS.DS_EST        AS ESTADO, " + CRLF
    cQuery += "     SDS.DS_TOTAL      AS VALOR, " + CRLF
    cQuery += "     SD1.D1_CF         AS CFOP, " + CRLF
    cQuery += "     SF4.F4_FINALID    AS DESCRICAO, " + CRLF
    cQuery += "     SF4.F4_TEXTO      AS TEXTO " + CRLF
    cQuery += " FROM  CKOCOL  CKO " + CRLF

    cQuery += " LEFT JOIN " + RetSQLName("SDS") + " SDS  " + CRLF
    cQuery += "    ON SDS.DS_FILIAL   = '" + FwxFilial("SDS") + "' " + CRLF
    cQuery += "   AND SDS.DS_CHAVENF  = CKO.CKO_CHVDOC" + CRLF
    cQuery += "   AND SDS.D_E_L_E_T_  = ' ' " + CRLF

    cQuery += " LEFT JOIN " + RetSQLName("SDT") + " SDT " + CRLF
    cQuery += "    ON SDT.DT_FILIAL   = '" + FwxFilial("SDT") + "' " + CRLF
    cQuery += "   AND SDT.DT_FORNEC   = SDS.DS_FORNEC " + CRLF
    cQuery += "   AND SDT.DT_LOJA     = SDS.DS_LOJA " + CRLF
    cQuery += "   AND SDT.DT_DOC      = SDS.DS_DOC " + CRLF
    cQuery += "   AND SDT.DT_SERIE    = SDS.DS_SERIE " + CRLF
    cQuery += "   AND SDT.D_E_L_E_T_  = ' ' " + CRLF

    cQuery += " LEFT JOIN " + RetSQLName("SF1") + " SF1 " + CRLF
    cQuery += "    ON SF1.F1_FILIAL   = '" + FwxFilial("SF1") + "' " + CRLF
    cQuery += "   AND SF1.F1_DOC      = SDS.DS_DOC " + CRLF
    cQuery += "   AND SF1.F1_SERIE    = SDS.DS_SERIE " + CRLF
    cQuery += "   AND SF1.F1_FORNECE  = SDS.DS_FORNEC " + CRLF
    cQuery += "   AND SF1.F1_LOJA     = SDS.DS_LOJA " + CRLF
    cQuery += "   AND SF1.D_E_L_E_T_  = ' ' " + CRLF

    cQuery += " LEFT JOIN " + RetSQLName("SD1") + " SD1 " + CRLF
    cQuery += "    ON SD1.D1_FILIAL   = '" + FwxFilial("SD1") + "' " + CRLF
    cQuery += "   AND SD1.D1_DOC      = SDS.DS_DOC " + CRLF
    cQuery += "   AND SD1.D1_SERIE    = SDS.DS_SERIE " + CRLF
    cQuery += "   AND SD1.D1_FORNECE  = SDS.DS_FORNEC " + CRLF
    cQuery += "   AND SD1.D1_LOJA     = SDS.DS_LOJA " + CRLF
    cQuery += "   AND SD1.D1_ITEM     = SDT.DT_ITEM " + CRLF   
    cQuery += "   AND SD1.D_E_L_E_T_  = ' ' " + CRLF 

    cQuery += " LEFT JOIN " + RetSQLName("SF4") + " SF4 " + CRLF
    cQuery += "    ON SF4.F4_FILIAL   = '" + FwxFilial("SF4") + "' " + CRLF
    cQuery += "   AND SF4.F4_CODIGO   = SD1.D1_TES " + CRLF
    cQuery += "   AND SF4.D_E_L_E_T_  = ' ' " + CRLF

    cQuery += " LEFT JOIN " + RetSQLName("SA2") + " SA2 " + CRLF
    cQuery += "    ON SA2.A2_FILIAL   = '" + FwxFilial("SA2") + "' " + CRLF
    cQuery += "   AND SA2.A2_CGC      = SDS.DS_CNPJ " + CRLF
    cQuery += "   AND SA2.D_E_L_E_T_  = ' ' " + CRLF

    cQuery += " WHERE CKO.CKO_FILIAL  = '" + xFilial("CKO") + "' " + CRLF
    cQuery += "   AND CKO.D_E_L_E_T_  = ' ' " + CRLF
    cQuery += "   AND SDS.DS_EMISSA BETWEEN '" + Dtos(MV_PAR01) + "' AND '" + Dtos(MV_PAR02) + "' " + CRLF
    cQuery += "   AND SDS.DS_STATUS IN (' ','B','D','E') " + CRLF
    cQuery += " ORDER BY SDS.DS_DOC "

    //Query := ChangeQuery(cQuery)
    
    DbUseArea(.T., "TOPCONN", TcGenQry(,, cQuery), cAliasQry, .F., .T.)
    (cAliasQry)->(DbGoTop())
    If (cAliasQry)->(Eof())
        MsgStop("Nenhum registro encontrado para os parâmetros informados.", "Atenção")
        (cAliasQry)->(DbCloseArea())
        Return Nil
    EndIf

    // Preenche a planilha com os dados encontrados
    While !(cAliasQry)->(Eof()) .And. !lEnd
        _cCHAVENF := (cAliasQry)->CHAVE_NF
        _cItemcta := (cAliasQry)->ITEMCTA 
        _cDocent  := (cAliasQry)->DOC_ENT
        _cCFOP    := (cAliasQry)->CFOP
        _cDescri  := (cAliasQry)->DESCRICAO
        _cTexto   := (cAliasQry)->TEXTO
        _dEmis    := (cAliasQry)->DATA_EMISSAO
        IF Empty(_cCHAVENF) .Or. ValType(_cCHAVENF) <> "U"
            _cCHAVENF := Space(3)//'Sem valor'
            //(cAliasQry)->(DbSkip()) 
            //LOOP           
        ENDIF        
        IF Empty(_dEmis) .Or. ValType(_dEmis) == "U"
            _dEmis := Space(8)//'20200201'
        ENDIF
        If Empty(_cItemcta) .Or. ValType(_cItemcta) == "U"
            _cItemcta := Space(3)//"Sem valor"
        EndIf
        If Empty(_cDocent) .Or. ValType(_cDocent) == "U"
            _cDocent := Space(3)//"Sem valor"
        EndIf
        If Empty(_cCFOP) .Or. ValType(_cCFOP) == "U"
            _cCFOP := Space(3)//"Sem valor"
        EndIf
        If Empty(_cDescri) .Or. ValType(_cDescri) == "U"
            _cDescri := Space(3)//"Sem valor"
        EndIf
        If Empty(_cTexto) .Or. ValType(_cTexto) == "U"
            _cTexto := Space(3)//"Sem valor"
        EndIf
        cDias := alltrim(STR((cAliasQry)->DIAS,3,0))
        
        If cDias == '0'
            cDias := '-'
        EndIf

       Do Case
        
        Case (cAliasQry)->ESPECIE == "109"
            _cEpecie := "NF-e"                   //Nota Fiscal Eletr?nica (Mercadoria / Entrada)
        Case (cAliasQry)->ESPECIE == "214"
            _cEpecie := "CT-e"                  //Conhecimento de Transporte Eletr?nico (CT-e)
        Case (cAliasQry)->ESPECIE == "273"
            _cEpecie := "CT-e OS"               //Conhecimento de Transporte Eletr?nico para Outros Servi?os (CT-e OS)
        Case (cAliasQry)->ESPECIE == "319"
            _cEpecie := "NFS-e"                 //Nota Fiscal de Servi?os Eletr?nica (NFS-e)
        Case (cAliasQry)->ESPECIE == "170"
            _cEpecie := "NF-e Saida"            //Transmiss?o/Emiss?o de NF-e"
        Case (cAliasQry)->ESPECIE == "171"
            _cEpecie := "NF-e Cancelamento"     //Cancelamento de NF-e"
        Case (cAliasQry)->ESPECIE == "172"
            _cEpecie := "NF-e Inutilizacao"     //Inutiliza??o de numera??o de NF-e
        Case (cAliasQry)->ESPECIE == "301"
            _cEpecie := "CC-e"                  //Carta de Corre??o Eletr?nica (CC-e)
        Otherwise
            _cEpecie := ""
        EndCase 
        _cNf    := (cAliasQry)->NF //IIF(Empty((cAliasQry)->NF)    , (cAliasQry)->NF_SDS , (cAliasQry)->NF    )
        //_cSerie := IIF(Empty((cAliasQry)->SER_NF), (cAliasQry)->SER_SDS, (cAliasQry)->SER_NF)/
        _oFwExcel:AddRow(cWorkSheet, cTable, {  ;
                                            StrZero(Val(_cNf),TAMSX3("F1_DOC")[1]) ,;
                                            (cAliasQry)->SER_NF,;//IIF(Empty((cAliasQry)->SER_NF), (cAliasQry)->SER_SDS, (cAliasQry)->SER_NF),;//  (cAliasQry)->ITEM,;
                                            _cEpecie,;
                                            (cAliasQry)->TIPO_NF,;
                                            _cItemcta,;
                                            (cAliasQry)->COD_FORN,;
                                            (cAliasQry)->LOJA_FORN,;
                                            SToD(_dEmis),;
                                            cDias,;
                                            (cAliasQry)->CNPJ_FORN,;
                                            (cAliasQry)->NOME_FORNECEDOR,;
                                            (cAliasQry)->CHAVE_NF,;
                                            _cDocent,;
                                            (cAliasQry)->ESTADO,;
                                            (cAliasQry)->VALOR,;
                                            _cCFOP,;
                                            _cDescri,;
                                            _cTexto;
        })
        (cAliasQry)->(DbSkip())
        oProcess:IncRegua1("Processando registro...")
    EndDo

    (cAliasQry)->(DbCloseArea())

    // Salva e abre o arquivo Excel localmente
    _cDir := cGetFile(_cType, OemToAnsi("Selecione a Pasta "), 0,, .T.,GETF_LOCALFLOPPY + GETF_LOCALHARD + GETF_NETWORKDRIVE + GETF_RETDIRECTORY,)
	If Empty(_cDir)
		MSGInfo("Necessario informar uma pasta para a Geracao do arquivo  !","ATENCAO")
		Break
	Endif
   	_cArqXML := _cDir + If(SubsTr(_cDir,Len(_cDir),1) <> "\","\","")+_cNomeArqXML
	Memowrite( _cArqXML + ".SQL",cQuery)
	If File(_cArqXML+".xls")
        If !MsgYesNo("Arquivo ja existe deseja sobrepor "+_cArqXML+".xls ?") 
			_lRet := .F.
			Break 
		Endif 
		If Ferase(_cArqXML+".xls") == -1	
			MSGInfo("Nao foi possivel apagar arquivo "+_cArqXML+"  !","ATENCAO")
			_lRet := .F.
			Break
		EndIf
	Endif
	_oFwExcel:Activate()
    _oFwExcel:GetXMLFile(AllTrim(_cArqXML))

    If File(_cArqXML)
        ShellExecute("Open", _cArqXML, "", "", 1)
    Else
        MsgAlert("Não foi possível gerar o arquivo Excel.", "Erro")
    EndIf 

Return Nil
