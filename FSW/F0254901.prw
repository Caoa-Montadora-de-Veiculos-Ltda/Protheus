
#Include "TOTVS.ch"

 
/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  F0254901  บ Autor:Eduardo Bego Mantoan  บ Data ณ  30/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Relat๓rio apura็ใo IPI                   			      บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/

User Function F0254901()

    Local aPergs   := {}

    Local cFilde   := Space(TamSX3('FT_FILIAL')[1])
    Local cFilate  := StrTran(cFilde, ' ', 'Z')
    Local cCodLaD  := Space(TamSX3('CDA_CODLAN')[1])
    Local cCodLaA  := StrTran(cCodLaD, ' ', 'Z')
    Local dEntrade := FirstDate(Date())
    Local dEntrada := LastDate(Date())

    //Adicionando os parametros do ParamBox
    aAdd(aPergs, {1, "Filial De",  cFilde,   "", ".T.", "", ".T.", 80,  .F.}) // MV_PAR01
    aAdd(aPergs, {1, "FIlial At้", cFilate,  "", ".T.", "", ".T.", 80,  .T.}) // MV_PAR02
    aAdd(aPergs, {1, "Tipo De",     cCodLaD,  "", ".T.", "AJCCK",  ".T.", 80,  .F.}) // MV_PAR03
    aAdd(aPergs, {1, "Tipo At้",    cCodLaA,  "", ".T.", "AJCCK",  ".T.", 80,  .T.}) // MV_PAR04
    aAdd(aPergs, {1, "De Digita็ใo",  dEntrade,    "",".T.","",".T.", 80,.T.})
    aAdd(aPergs, {1, "At้ Digita็ใo", dEntrada,   "",".T.","",".T.", 80,.T.})

    //Se a pergunta for confirma, cria as definicoes do relatorio
    If ParamBox(aPergs, "Informe os parโmetros", , , , , , , , , .F., .F.)

        MsgRun("Gerando Relat๓rio","Aguarde o processamento",{|| GeraRel() })	
    
	    MsgInfo("Relat๓rio finalizado","Aten็ใo")

    EndIf

Return
 
  /*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  GeraRel   Autor:Eduardo Bego Mantoan  บ Data ณ  30/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Relat๓rio apura็ใo IPI                   			      บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function GeraRel()

    Local cAlias        := GetNextAlias()

    Local cQuery        := ""

    Local oExcel

    Local cArquivo      := ""

    Local cWorkSheet    := "Apuracao_IPI"
    Local cTitulo       := "Apura็ใo IPI"
   
    Local oFWMsExcel 
     
    cQuery := " Select CDA_FILIAL   , CDA_TPMOVI    , CDA_ESPECI    , CDA_FORMUL    , CDA_NUMERO    , CDA_SERIE     , CDA_CLIFOR    , CDA_LOJA  , "
    cQuery += "     FT_EMISSAO      , FT_ENTRADA    , CDA_NUMITE    , CDA_SEQ       , CDA_CODLAN    , CDA_CALPRO    , CDA_BASE      , CDA_ALIQ  , "
    cQuery += "     CDA_VALOR       , CDA_TPREG     , CDA_CODOLD    , CDA_IFCOMP    , CDA_TPLANC    , CDA_VL197     , CDA_CODREF    , CDA_CLANC , "
    cQuery += "     CDA_SDOC        , CDA_UFGNRE    , CDA_GNRE      , CDA_GUIA      , CDA_TXTDSC    , CDA_CODCPL    , CDA_CODMSG    , CDA_VLOUTR, "
    cQuery += "     CDA_REGCAL      , CDA_OPBASE    , CDA_OPALIQ    , CDA_IDMSG     , CDA_AGRLAN    , CDA_TPNOTA    , CDA_ORIGEM "
    cQuery += " From "+ RetSqlName("CDA") + " CDA "
    cQuery += " Inner Join "+ RetSqlName("SFT") + " SFT on  FT_FILIAL =	CDA_FILIAL And FT_TIPOMOV = CDA_TPMOVI And FT_ESPECIE = CDA_ESPECI And FT_SERIE = CDA_SERIE "
    cQuery += "     And FT_NFISCAL = CDA_NUMERO And FT_CLIEFOR = CDA_CLIFOR And FT_LOJA = CDA_LOJA And FT_ITEM = CDA_NUMITE"
    cQuery += " Inner Join "+ RetSqlName("CCK") + " CCK on CDA_CODLAN = CCK_CODAJU "
    cQuery += " Where CDA.D_E_L_E_T_ = ' ' "
    cQuery += " And SFT.D_E_L_E_T_ = ' ' "
    cQuery += " And CCK.D_E_L_E_T_ = ' ' "
    cQuery += " And FT_DTCANC = ' ' "
    cQuery += " And FT_FILIAL between   '"+ AllTrim(MV_PAR01) +"' And '"+ AllTrim(MV_PAR02) +"' "
    cQuery += " And FT_ENTRADA between  '"+ DtoS((MV_PAR05)) +"' And '"+ DtoS((MV_PAR06)) +"' "
    cQuery += " And CCK_CODAJU between  '"+ AllTrim(MV_PAR03) +"' And '"+ AllTrim(MV_PAR04) +"' "
    cQuery += " Order By CDA_FILIAL, CDA_TPMOVI, CDA_ESPECI, CDA_SERIE, CDA_NUMERO, CDA_CLIFOR, CDA_LOJA, CDA_NUMITE "

    cQuery := ChangeQuery(cQuery)

    DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cAlias),.F.,.T.)

    // Chamado 000994 (24/11/2026): datas vem da query como texto AAAAMMDD; converte para data,
    // para irem ao Excel como data (DD/MM/AAAA) e nao como texto
    TcSetField(cAlias, "FT_EMISSAO", "D", 8, 0)
    TcSetField(cAlias, "FT_ENTRADA", "D", 8, 0)

    (cAlias)->(dbGoTop())

    If (cAlias)->(!Eof())

        cArquivo    := AllTrim(BPatch()) + "ApuracaoIPI_" + DtoS(Date()) + "_" + StrTran(Time(),":","_") + ".xlsx" // Chamado 000994: extensao era ".xslx"

        oFWMsExcel  := FWMSExcelXLSX():New()

        //Criando a aba da planilha
        oFWMsExcel:AddworkSheet(cWorkSheet)
        
        //Criando a Tabela e as colunas
        oFWMsExcel:AddTable(cWorkSheet, cTitulo)

        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Filial"        ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Tp movimento"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Espec. Doc."   ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Formul. Prop"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Num. Doc."     ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"S้rie Doc."    ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Cod. Cli/For"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Loja Cli/For"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Emissao"       ,1,4) // Chamado 000994: formato data (era 1, texto)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Dt Entrada"    ,1,4) // Chamado 000994: formato data (era 1, texto)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Num. Item"     ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Seq. Manut."   ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"C๓d. Lanc."    ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Calc Sistema"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Valor Base"    ,3,3)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Aliquota"      ,3,3)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Valor"         ,3,3)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Tp Registro"   ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Cod.Lan.Ant"   ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Obs.Lanc.Fis"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Tipo A/N"      ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Vl.Reg.197"    ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"C๓d.Reflexo"   ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Desc. Lanc"    ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"S้rie Doc."    ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"UF GNRE"       ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"GNRE"          ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Guia/Titulo"   ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Cod Msg Desc"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Cod Msg Comp"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Cod Msg Lanc"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Vlr ICMS Out"  ,3,3)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Reg. Calculo"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Op. Base"      ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Op. Aliquota"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Id Msg CJL"    ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Agrup CodLan"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"Tipo da Nota"  ,1,1)
        oFWMsExcel:AddColumn(cWorkSheet,cTitulo,"CMP. Origem"   ,1,1)
    
        While (cAlias)->(!Eof())
            
            oFWMsExcel:AddRow(cWorkSheet, cTitulo, {;
                    (cAlias)->CDA_FILIAL,;
                    (cAlias)->CDA_TPMOVI,;
                    (cAlias)->CDA_ESPECI,;
                    (cAlias)->CDA_FORMUL,;
                    (cAlias)->CDA_NUMERO,;
                    (cAlias)->CDA_SERIE,;
                    (cAlias)->CDA_CLIFOR,;
                    (cAlias)->CDA_LOJA,;
                    (cAlias)->FT_EMISSAO,;
                    (cAlias)->FT_ENTRADA,;
                    (cAlias)->CDA_NUMITE,;
                    (cAlias)->CDA_SEQ,;
                    (cAlias)->CDA_CODLAN,;
                    (cAlias)->CDA_CALPRO,;
                    (cAlias)->CDA_BASE,;
                    (cAlias)->CDA_ALIQ,;
                    (cAlias)->CDA_VALOR,;
                    (cAlias)->CDA_TPREG,;
                    (cAlias)->CDA_CODOLD,;
                    (cAlias)->CDA_IFCOMP,;
                    (cAlias)->CDA_TPLANC,;
                    (cAlias)->CDA_VL197,;
                    (cAlias)->CDA_CODREF,;
                    (cAlias)->CDA_CLANC,;
                    (cAlias)->CDA_SDOC,;
                    (cAlias)->CDA_UFGNRE,;
                    (cAlias)->CDA_GNRE,;
                    (cAlias)->CDA_GUIA,;
                    (cAlias)->CDA_TXTDSC,;
                    (cAlias)->CDA_CODCPL,;
                    (cAlias)->CDA_CODMSG,;
                    (cAlias)->CDA_VLOUTR,;
                    (cAlias)->CDA_REGCAL,;
                    (cAlias)->CDA_OPBASE,;
                    (cAlias)->CDA_OPALIQ,;
                    (cAlias)->CDA_IDMSG,;
                    (cAlias)->CDA_AGRLAN,;
                    (cAlias)->CDA_TPNOTA,;
                    (cAlias)->CDA_ORIGEM;
            })
            
            (cAlias)->(DbSkip())
        EndDo

        //Ativando o arquivo e gerando o xml
        oFWMsExcel:Activate()
        oFWMsExcel:GetXMLFile(cArquivo)
        
        //Abrindo o excel e abrindo o arquivo xml
        // Chamado 000994: sem Excel na estacao, avisa onde o arquivo foi gravado em vez de cair em erro
        If ApOleClient("MsExcel")
            oExcel := MsExcel():New()
            oExcel:WorkBooks:Open(cArquivo)
            oExcel:SetVisible(.T.)
            oExcel:Destroy()
        Else
            MsgInfo("Relat๓rio gravado em: " + cArquivo + CRLF + "O Microsoft Excel nใo foi encontrado nesta esta็ใo para abrir o arquivo.", "Aten็ใo")
        EndIf
    Else
        Alert("Nenhum registro encontrado com os dados atuais")
    EndIf 
   
    (cAlias)->(DbCloseArea())

Return


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  ณBPatch บAutor Eduardo Bego Mantoan  บ Data ณ 03/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ                                                            บฑฑ
ฑฑบ          ณ                                                            บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณ AP                                                         บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/

Static Function BPatch()

    cPath := cGetFile( "Defina o diret๓rio | ", OemToAnsi("Selecione Diretorio que serแ gravado o relat๓rio formato .Xlsx"),      ,""    ,.f.   ,GETF_RETDIRECTORY + GETF_LOCALFLOPPY + GETF_LOCALHARD + GETF_NETWORKDRIVE,.F.)
    
Return cPath 


