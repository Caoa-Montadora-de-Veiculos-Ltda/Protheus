#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'parmtype.ch'
#Include "TBICONN.CH"
#Include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF035
    Função para o envio do arquivo .txt "Arquivo de Faturamento" (ENVIADO PELA CAOA) - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 19/12/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
        MMMM_DDMMAAAA_SSSSS
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        SSSSS = número sequencial do lote
        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF035(aLote) // Recebe array com as notas selecionadas para envio do arquivo de faturamento

Local lRet      := .F.
Local nPos      := 0
Local cAliasNF 	:= ""
Local aLinha    := {}
Local aDet      := {}
local nTotal    := 0

Local cDocNf    := ""
Local cSerieNf  := ""
Local cCliente  := ""
Local cLoja     := ""
/*
For nPos := 1 To Len(aLote)

    cDocNf   := AllTrim( aLote[nPos][1][2] )
    cSerieNf := AllTrim( aLote[nPos][2][2] )
    cCliente := AllTrim( aLote[nPos][3][2] )
    cLoja    := AllTrim( aLote[nPos][4][2] )

    // Busca o XML
    cXml := U_ZGENXML( cDocNf, cSerieNf ) // Funcao que consulta o XML

    // Salvar o XML no mesmo diretório do arquivo .txt
    GeraXML( cXML , cDocNf , cSerieNf )

Next nPos
*/
For nPos := 1 To Len(aLote)

    cAliasNF 	:= GetNextAlias()
    aLinha      := {}

    cDocNf   := AllTrim( aLote[nPos][1][2] )
    cSerieNf := AllTrim( aLote[nPos][2][2] )
    cCliente := AllTrim( aLote[nPos][3][2] )
    cLoja    := AllTrim( aLote[nPos][4][2] )

    // Busca o XML
    cXml := U_ZGENXML( cDocNf, cSerieNf ) // Funcao que consulta o XML

    // Salvar o XML no mesmo diretório do arquivo .txt
    GeraXML( cXML , cDocNf , cSerieNf )

    // Busca informações da Notas Fiscais
    BeginSql Alias cAliasNF  
        SELECT 
            SF2.F2_FILIAL   AS FILIAL,
            SF2.F2_DOC      AS DOC,
            SF2.F2_SERIE    AS SERIE,
            SF2.F2_CHVNFE   AS CHVNFE,   
            SF2.F2_CLIENTE  AS CLIENTE,
            SF2.F2_LOJA     AS LOJA,
            SA1.A1_CGC      AS CGC,
            SA1.A1_NOME     AS NOMECLI,
            SF2.F2_EMISSAO  AS EMISSAO,
            SF2.F2_VALBRUT  AS VALBRUT,
            SD2.D2_ITEM     AS ITEM,
            SD2.D2_COD      AS COD,
            SB1.B1_DESC     AS DESCRICAO,
            SD2.D2_NUMSERI  AS CHASSI,
            //VV1.VV1_CODMAR  AS MARCA,
            VE1.VE1_DESMAR  AS DESMARCA,
            VV1.VV1_FABMOD  AS ANOMODELO
            //SD2.D2_QUANT,
            //SD2.D2_TOTAL
        FROM %Table:SF2% SF2
        LEFT JOIN %Table:SD2% SD2
            ON SD2.D2_FILIAL = SF2.F2_FILIAL
            AND SD2.D2_DOC = SF2.F2_DOC
            AND SD2.D2_SERIE = SF2.F2_SERIE
            AND SD2.D2_CLIENTE = SF2.F2_CLIENTE
            AND SD2.D2_LOJA = SF2.F2_LOJA
            AND SD2.%notDel%
        LEFT JOIN %Table:SB1% SB1
            ON SB1.B1_FILIAL = %xFilial:SB1%
            AND SB1.B1_COD = SD2.D2_COD
            AND SB1.%notDel%
        LEFT JOIN %Table:SA1% SA1
            ON SA1.A1_FILIAL = %xFilial:SA1%
            AND SA1.A1_COD = SF2.F2_CLIENTE
            AND SA1.A1_LOJA = SF2.F2_LOJA
            AND SA1.%notDel%
        LEFT JOIN %Table:VV1% VV1
            ON VV1.VV1_FILIAL = %xFilial:VV1%
            AND VV1.VV1_CHASSI = SD2.D2_NUMSERI
            AND VV1.%notDel%
        LEFT JOIN %Table:VE1% VE1
            ON VE1.VE1_FILIAL = %xFilial:VE1%
            AND VE1.VE1_CODMAR = VV1.VV1_CODMAR
            AND VE1.%notDel%
        WHERE SF2.F2_FILIAL = %xFilial:SF2%
            AND SD2.D2_DOC      = %Exp:cDocNf%
            AND SD2.D2_SERIE    = %Exp:cSerieNf%
            AND SD2.D2_CLIENTE  = %Exp:cCliente%
            AND SD2.D2_LOJA     = %Exp:cLoja%
            AND SF2.%notDel%
    EndSQL

    If (cAliasNF)->(Eof())

        return

    Endif

    // Monta Detalhes
    aAdd( aLinha , { "cCnpjDealer"    , Substr( AllTrim( (cAliasNF)->CGC ) , 1 , 14 )                                } ) // [n][1][01] //CNPJ_DEALER (CONCESSIONARIA) | 14 Caracteres
    aAdd( aLinha , { "cNomeDealer"    , PadR( Substr( AllTrim( (cAliasNF)->NOMECLI ) , 1 , 40 ) , 40 )               } ) // [n][1][02] //DEALER (NOME CONCESSIONARIA) | 40 caracteres
    aAdd( aLinha , { "cTpProduto"     , "1"                                                                          } ) // [n][1][03] //TIPO_PRODUTO | verificar como identificar o tipo do produto | 1 Caracter
    aAdd( aLinha , { "cNumNF"         , PadL( AllTrim( (cAliasNF)->DOC ) , 10 , "0" )                                } ) // [n][1][04] //NUM_NF | 10 caracteres
    aAdd( aLinha , { "cSerieNF"       , AllTrim( (cAliasNF)->SERIE )                                                 } ) // [n][1][05] //SERIE
    aAdd( aLinha , { "cChaveNF"       , (cAliasNF)->CHVNFE                                                           } ) // [n][1][06] //CHAVE_NF | 44 caracteres
    aAdd( aLinha , { "cDtEmissao"     , StrTran( DtoC( STOD( (cAliasNF)->EMISSAO ) ), "/", "" )                      } ) // [n][1][07] //DT_EMISSAO_NF | 8 caracteres no formato DDMMAAAA
    aAdd( aLinha , { "cNumInt"        , PadL( AllTrim( (cAliasNF)->DOC ) , 10 , "0" )                                } ) // [n][1][08] //NUM_INTERNO // Pode ser o número da NF | 10 caracteres
    aAdd( aLinha , { "cTpBem"         , "1"                                                                          } ) // [n][1][09] //TIPO_BEM | verificar como identificar o tipo do produto | 1 Caracter
    aAdd( aLinha , { "cMarca"         , PadR( Substr( AllTrim( (cAliasNF)->DESMARCA ) , 1 , 15 ) , 15 )              } ) // [n][1][10] //MARCA | 15 caracteres
    aAdd( aLinha , { "cModelo"        , PadR( Substr( AllTrim( (cAliasNF)->DESCRICAO ) , 1 , 60 ) , 60 )             } ) // [n][1][11] //MODELO | 60 caracteres
    aAdd( aLinha , { "cChassi"        , PadR( Substr( AllTrim( (cAliasNF)->CHASSI ) , 1 , 20 ) , 20 )                } ) // [n][1][12] //CHASSI | 20 caracteres
    aAdd( aLinha , { "cPlaca"         , "       "                                                                    } ) // [n][1][13] //PLACA | 7 caracteres (considerando que pode não ter placa)
    aAdd( aLinha , { "cAnoFab"        , Substr( AllTrim( (cAliasNF)->ANOMODELO ) , 1 , 4 )                           } ) // [n][1][14] //ANO_FAB | 4 caracteres
    aAdd( aLinha , { "cAnoMod"        , Substr( AllTrim( (cAliasNF)->ANOMODELO ) , 5 , 8 )                           } ) // [n][1][15] //ANO_MODELO | 4 caracteres
    aAdd( aLinha , { "cVlrUnit"       , PadL( AllTrim( StrTran( Transform( (cAliasNF)->VALBRUT, "999999999.99" ), ".", "" ) ), 12, "0" )    } ) // [n][1][16] //VALOR | valor da NF | 12 caracteres
    aAdd( aLinha , { "cNumSeq"        , PadL( cValToChar( nPos ) , 5 , "0" )                                         } ) // [n][1][17] //NUM_SEQUENCIAL | Número sequencial de identificação de NF dentro do lote. Como vamos mandar uma NF por lote, sempre será 00001 | 5 caracteres

    aAdd( aLinha , { "cCliente"       , cCliente                                                                     } ) // [n][1][18] // Cliente
    aAdd( aLinha , { "cLoja"          , cLoja                                                                        } ) // [n][1][19] // Loja

    AAdd(aDet, aLinha)

    nTotal += (cAliasNF)->VALBRUT

    If Select(cAliasNF) <> 0

		(cAliasNF)->(DbCloseArea())
		Ferase(cAliasNF+GetDBExtension())

	Endif  

Next nPos

// Gerar o arquivo .txt conforme layout definido pela SAFRA
lRet := GeraTXT( aDet , nTotal )

Return lRet

/*/{Protheus.doc} GeraXML
    Gerar o arquivo .XML
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 23/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraXML( cXML , cDocNf , cSerieNf )

Local oFWriter  := Nil
Local cLocalArq := ""   // local do arquivo
Local cNomeXML  := ""   // nome completo do arquivo

If Empty(cXML)

    cXML := cDocNf + "_" + cSerieNf

Endif

cNomeXML  := cDocNf + "_" + cSerieNf + ".xml"

cLocalArq := "/floorplan/Envio/" // local do arquivo
cArq      := cLocalArq + cNomeXML

//Se o arquivo existir, irá apagar
If File(cArq)

    FErase(cArq)
    
EndIf

//Cria o objeto do arquivo
oFWriter := FWFileWriter():New(cArq, .T.)

If oFWriter:Create() // se criar o arquivo preenche com as informações da Nota

    oFWriter:Write( cXML ) // Escreve o conteúdo XML no arquivo

EndIf

oFWriter:Close() // Fecha o arquivo

Return

/*/{Protheus.doc} GeraTXT
    Gerar o arquivo .txt conforme layout definido pela SAFRA
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 23/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraTXT( aDet , nTotal )

Local oFWriter      := Nil
Local cLocal        := ""   // Definir o local do arquivo
Local cArquivo      := ""   // Definir o nome completo do arquivo
Local cArq          := ""   // Definir o nome completo do arquivo
Local cLote         := ""   // Lote é um sequencial diário. A cada dia deve iniciar com 00001
Local cData         := ""   // Data no formato DDMMAAAA
//Local cDoc          := ""   // Número da Nota Fiscal
//Local cSerie        := ""   // Série da Nota Fiscal
Local cHeader       := ""
Local cDetalhes     := ""
Local lOk           := .F.
Local n             := 0
Local aDetalhesLote := {}

// Dados do Arquivo - Header
Local cTpRegistro   := "1"                                                                              // Tipo de registro - Header
Local cCNPJFIDC     := AllTrim(SuperGetMV("CMV_FAT027",,"64542801000161"))                              // CNPJ_FIDC
Local cNomeFIDC     := AllTrim(SuperGetMV("CMV_FAT028",,"CAOA FUNDO DE INVESTIMENTO EM DIREITO CR"))    // FIDC
Local cCNPJMontad   := AllTrim(SuperGetMV("CMV_FAT023",,"03471344000177"))                              // CNPJ_MONTADORA
Local cMontad       := AllTrim(SuperGetMV("CMV_FAT024",,"CAOA MONTADORA DE VEICULOS LTDA"))             // MONTADORA
Local cModOper      := "1"                                                                              // MOD_OPERACAO | Pode considerar como “1”

// Dados do Arquivo - Detalhes
Local cCnpjDealer   := ""
Local cNomeDealer   := ""
Local cTpProduto    := ""
Local cNumNF        := ""
Local cSerieNF      := ""
Local cChaveNF      := ""
Local cDtEmissao    := ""
Local dDtEmissao    
Local cNumInt       := ""
Local cTpBem        := ""
Local cMarca        := ""
Local cModelo       := ""
Local cChassi       := ""
Local cPlaca        := ""
Local cAnoFab       := ""
Local cAnoMod       := ""
Local cVlrUnit      := ""
Local nVlrUnit      := 0
Local cVlrTot       := ""
Local nVlrTot       := 0
Local cNumSeq       := ""

Local cCliente      := ""
Local cLoja         := ""

Private cCodEmpFP   := AllTrim(SuperGetMV("CMV_FAT025",,"22557"))   // Definir o código da montadora no sistema Floor Plan

cData := StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )
cLote := GeraLote() //Busca o numero do lote (sequencial diário)

cLocal   := "/floorplan/Envio/" // Definir o local do arquivo
cArquivo := cCodEmpFP + "_" + cData + "_" + cLote + ".txt"   // MMMM_DDMMAAAA_SSSSS
cArq     := cLocal + cArquivo

//Se o arquivo existir, irá apagar para recriar
If File(cArq)

    FErase(cArq)

EndIf

//Cria o arquivo
oFWriter := FWFileWriter():New(cArq, .T.)

If oFWriter:Create() // se criar o arquivo preenche com as informações da Nota

    aDetalhesLote := aClone(aDet) // Clona o array de notas para manipulação

    cQtdItens := PadL( cValToChar( Len(aDetalhesLote) ) , 5 , "0" ) // QTD_BENS | Quantidade de bens no lote | Verificar a quantidade de itens por nota (5 caracteres)

    //Monta Header
    cTpRegistro := Substr( cTpRegistro , 1 , 1 )                                // TIPO_REGISTRO                    | 01 caracter
    cCNPJFIDC   := Substr( cCNPJFIDC , 1 , 14 )                                 // CNPJ_FIDC                        | 14 caracteres
    cNomeFIDC   := PadR( Substr( cNomeFIDC , 1 , 40 ) , 40 )                    // FIDC                             | 40 caracteres
    cCNPJMontad := Substr( cCNPJMontad , 1 , 14 )                               // CNPJ_MONTADORA                   | 14 caracteres
    cMontad     := PadR( Substr( cMontad , 1 , 40 ) , 40 )                      // MONTADORA                        | 40 caracteres
    cModOper    := Substr( cModOper , 1 , 1 )                                   // MOD_OPERACAO considerar como “1” | 01 caracter
    cQtdItens   := cQtdItens                                                    // QTD_BENS                         | 05 caracteres
    cVlrTot     := PadL( AllTrim( StrTran( Transform( nTotal, "999999999.99" ), ".", "" ) ), 12, "0" ) //PadL( StrTran( cValToChar( nTotal ) , "." , "") , 12 , "0" ) // VALOR_TOTAL                      | 12 caracteres
    nVlrTot     := val(cVlrTot) / 100

    cHeader := cTpRegistro + cCNPJFIDC + cNomeFIDC + cCNPJMontad + cMontad + cModOper + cData + cQtdItens + cVlrTot + cLote

    // Insere Header no arquivo
    oFWriter:Write( cHeader + CRLF )

    For n := 1 To Len(aDetalhesLote)

        // Monta Detalhes
        cCnpjDealer := aDetalhesLote[n][1][2]     //CNPJ_DEALER (CONCESSIONARIA)    | 14 Caracteres
        cNomeDealer := aDetalhesLote[n][2][2]     //DEALER (NOME CONCESSIONARIA)    | 40 caracteres
        cTpProduto  := aDetalhesLote[n][3][2]     //TIPO_PRODUTO                    | verificar como identificar o tipo do produto | 1 Caracter
        cNumNF      := aDetalhesLote[n][4][2]     //NUM_NF                          | 10 caracteres
        cSerieNF    := aDetalhesLote[n][5][2]     //SERIE                           | 03 caracteres
        cChaveNF    := aDetalhesLote[n][6][2]     //CHAVE_NF                        | 44 caracteres
        cDtEmissao  := aDetalhesLote[n][7][2]     //DT_EMISSAO_NF                   | 8 caracteres no formato DDMMAAAA
        cNumInt     := aDetalhesLote[n][8][2]     //NUM_INTERNO número da NF        | 10 caracteres
        cTpBem      := aDetalhesLote[n][9][2]     //TIPO_BEM                        | verificar como identificar o tipo do produto | 1 Caracter
        cMarca      := aDetalhesLote[n][10][2]    //MARCA                           | 15 caracteres
        cModelo     := aDetalhesLote[n][11][2]    //MODELO                          | 60 caracteres
        cChassi     := aDetalhesLote[n][12][2]    //CHASSI                          | 20 caracteres
        cPlaca      := aDetalhesLote[n][13][2]    //PLACA                           | 7 caracteres (considerando que pode não ter placa)
        cAnoFab     := aDetalhesLote[n][14][2]    //ANO_FAB                         | 4 caracteres
        cAnoMod     := aDetalhesLote[n][15][2]    //ANO_MODELO                      | 4 caracteres
        cVlrUnit    := aDetalhesLote[n][16][2]    //VALOR // valor da NF            | 12 caracteres
        cNumSeq     := aDetalhesLote[n][17][2]    //NUM_SEQUENCIAL                  | Número sequencial de identificação de NF dentro do lote. Como vamos mandar uma NF por lote, sempre será 00001 | 5 caracteres

        cDetalhes := cCnpjDealer + cNomeDealer + cTpProduto + cNumNF + cChaveNF + cDtEmissao + cNumInt + cTpBem + cMarca + cModelo + cChassi + cPlaca + cAnoFab + cAnoMod + cVlrUnit + cNumSeq

        // Insere Detalhes no arquivo
        oFWriter:Write( cDetalhes + CRLF )

        cCliente   := aDetalhesLote[n][18][2]
        cLoja      := aDetalhesLote[n][19][2]
        dDtEmissao := STOD( SubStr(cDtEmissao,5,4) + SubStr(cDtEmissao,3,2) + SubStr(cDtEmissao,1,2) ) 
        If Left(cNumNF,1) == "0"
            cNumNF := SubStr(cNumNF,2)
        EndIf
        nVlrUnit := val(cVlrUnit) / 100

        If RecLock( "ZB1", .T. ) // Logs de NF

            //                                         ID | CAMPO                           | TAMANHO       | TIPO X3 | TAMANHO X3 |
            ZB1->ZB1_FILIAL     := FWXFilial("ZB1") // 01 | Filial                          | 10 Caracteres | C       | 10         |
            ZB1->ZB1_CNPJCL     := cCnpjDealer      // 02 | CNPJ_DEALER (CONCESSIONARIA)    | 14 Caracteres | C       | 15         |
            ZB1->ZB1_NOMCLI     := cNomeDealer      // 03 | DEALER (NOME CONCESSIONARIA)    | 40 Caracteres | C       | 40         |
            ZB1->ZB1_CLIENT     := cCliente         // 04 | cCliente                        | 06 Caracteres | C       | 06         |
            ZB1->ZB1_LOJA       := cLoja            // 05 | cLoja                           | 02 Caracteres | C       | 02         |
            ZB1->ZB1_TIPO       := cTpProduto       // 06 | TIPO_PRODUTO                    | 01 Caracteres | C       | 01         |
            ZB1->ZB1_LOTE       := cLote            // 07 | cLote                           | 05 Caracteres | C       | 05         |
            ZB1->ZB1_DTLOTE     := Date()           // 08 | data lote                       | 08 Caracteres | D       | 08         |
            ZB1->ZB1_STATUS     := "3"              // 09 | Status do envio do lote         | 01 Caracteres | C       | 01         |
            ZB1->ZB1_DOC        := cNumNF           // 10 | NUM_NF                          | 10 Caracteres | C       | 09         |
            ZB1->ZB1_SERIE      := cSerieNF         // 11 | SERIE                           | 03 Caracteres | C       | 03         |
            ZB1->ZB1_CHVNFE     := cChaveNF         // 12 | CHAVE_NF                        | 44 Caracteres | C       | 44         |
            ZB1->ZB1_EMISSA     := dDtEmissao       // 13 | DT_EMISSAO_NF                   | 08 Caracteres | D       | 08         |
            ZB1->ZB1_NUMINT     := cNumInt          // 14 | NUM_INTERNO número da NF        | 10 Caracteres | C       | 10         |
            ZB1->ZB1_TPBEM      := cTpBem           // 15 | TIPO_BEM                        | 01 Caracteres | C       | 01         |
            ZB1->ZB1_MARCA      := cMarca           // 16 | MARCA                           | 15 Caracteres | C       | 15         |
            ZB1->ZB1_MODEL      := cModelo          // 17 | MODELO                          | 60 Caracteres | C       | 60         |
            ZB1->ZB1_CHASSI     := cChassi          // 18 | CHASSI                          | 20 Caracteres | C       | 20         |
            ZB1->ZB1_PLACA      := cPlaca           // 19 | PLACA                           | 07 Caracteres | C       | 07         |
            ZB1->ZB1_ANOFAB     := cAnoFab          // 20 | ANO_FAB                         | 04 Caracteres | C       | 04         |
            ZB1->ZB1_ANOMOD     := cAnoMod          // 21 | ANO_MODELO                      | 04 Caracteres | C       | 04         |
            ZB1->ZB1_VALOR      := nVlrUnit         // 22 | VALOR // valor da NF            | 12 Caracteres | N       | 14,2       |
            ZB1->ZB1_NUMSEQ     := cNumSeq          // 23 | NUM_SEQUENCIAL                  | 05 Caracteres | C       | 05         |
            ZB1->ZB1_MOTIVO     := ""               // 24 | motivo (Retorno)                | 01 Caracteres | C       | 01         |
            ZB1->ZB1_ARQUIV     := cArquivo         // 25 | arquvio                         | 30 Caracteres | C       | 30         |

            ZB1->(MsUnLock())

        EndIf

    Next

EndIf

oFWriter:Close() // Fecha o arquivo

//Se o arquivo existir, marca OK
If File(cArq)

    lOk := .T.

EndIf

If lOk // Se OK na geração do arquivo

    If RecLock( "ZB2", .T. ) //Logs de integração - ZB2
        
        //                                                 ID | CAMPO ARQUIVO                    | TAMANHO       | TIPO X3 | TAMANHO X3 |
        ZB2->ZB2_FILIAL := FWXFilial("ZB2")             // 01 | filial                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_TIPO   := cTpRegistro                  // 02 | TIPO_REGISTRO                    | 01 Caracteres | C       | 01         |
        ZB2->ZB2_CNPJFI := cCNPJFIDC                    // 03 | CNPJ_FIDC                        | 14 Caracteres | C       | 14         |
        ZB2->ZB2_FIDC   := cNomeFIDC                    // 04 | FIDC                             | 40 Caracteres | C       | 40         |
        ZB2->ZB2_CNPJMO := cCNPJMontad                  // 05 | CNPJ_MONTADORA                   | 14 Caracteres | C       | 14         |
        ZB2->ZB2_MONTAD := cMontad                      // 06 | MONTADORA                        | 40 Caracteres | C       | 40         |
        ZB2->ZB2_MODOPE := cModOper                     // 07 | MOD_OPERACAO considerar como “1” | 01 Caracteres | C       | 01         |
        ZB2->ZB2_DATA   := Date()                       // 08 | DATA                             | 08 Caracteres | D       | 08         |
        ZB2->ZB2_QTDLT  := cQtdItens                    // 09 | QTD_BENS                         | 05 Caracteres | C       | 05         |
        ZB2->ZB2_VLRLT  := nVlrTot                      // 10 | VALOR_TOTAL                      | 12 Caracteres | N       | 14,2       |
        ZB2->ZB2_LOTE   := cLote                        // 11 | NUM_SEQUENCIAL                   | 05 Caracteres | C       | 05         |
        ZB2->ZB2_HORA   := Time()                       // 12 | hora                             | 05 Caracteres | C       | 05         |
        ZB2->ZB2_STATUS := "Enviado"                    // 13 | status                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_OBS    := "Arquivo enviado para SAFRA" // 14 | Observacao                       | MEMO          | MEMO    | MEMO       |
        ZB2->ZB2_USER   := __cUserID                    // 15 | ID usuario                       | 06 Caracteres | C       | 06         |
        ZB2->ZB2_ARQUIV := cArquivo                     // 16 | nome do arquivo                  | 30 Caracteres | C       | 30         |
        ZB2->ZB2_FONTE  := "ZFATF035"                   // 17 | fonte que gerou o arquivo        | 10 Caracteres | C       | 10         |

        ZB2->(MsUnLock())

    EndIf

Else // SE TIVER ERRO NA GERACAO DO ARQUIVO

    If RecLock( "ZB2", .T. )
        
        //                                                 ID | CAMPO ARQUIVO                    | TAMANHO       | TIPO X3 | TAMANHO X3 |
        ZB2->ZB2_FILIAL := FWXFilial("ZB2")             // 01 | filial                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_TIPO   := cTpRegistro                  // 02 | TIPO_REGISTRO                    | 01 Caracteres | C       | 01         |
        ZB2->ZB2_CNPJFI := cCNPJFIDC                    // 03 | CNPJ_FIDC                        | 14 Caracteres | C       | 14         |
        ZB2->ZB2_FIDC   := cNomeFIDC                    // 04 | FIDC                             | 40 Caracteres | C       | 40         |
        ZB2->ZB2_CNPJMO := cCNPJMontad                  // 05 | CNPJ_MONTADORA                   | 14 Caracteres | C       | 14         |
        ZB2->ZB2_MONTAD := cMontad                      // 06 | MONTADORA                        | 40 Caracteres | C       | 40         |
        ZB2->ZB2_MODOPE := cModOper                     // 07 | MOD_OPERACAO considerar como “1” | 01 Caracteres | C       | 01         |
        ZB2->ZB2_DATA   := Date()                       // 08 | DATA                             | 08 Caracteres | D       | 08         |
        ZB2->ZB2_QTDLT  := cQtdItens                    // 09 | QTD_BENS                         | 05 Caracteres | C       | 05         |
        ZB2->ZB2_VLRLT  := nVlrTot                      // 10 | VALOR_TOTAL                      | 12 Caracteres | N       | 14,2       |
        ZB2->ZB2_LOTE   := cLote                        // 11 | NUM_SEQUENCIAL                   | 05 Caracteres | C       | 05         |
        ZB2->ZB2_HORA   := Time()                       // 12 | hora                             | 05 Caracteres | C       | 05         |
        ZB2->ZB2_STATUS := "Erro"                       // 13 | status                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_OBS    := "Erro na geracao do Arquivo" // 14 | Observacao                       | MEMO          | MEMO    | MEMO       |
        ZB2->ZB2_USER   := __cUserID                    // 15 | ID usuario                       | 06 Caracteres | C       | 06         |
        ZB2->ZB2_ARQUIV := cArquivo                     // 16 | nome do arquivo                  | 30 Caracteres | C       | 30         |
        ZB2->ZB2_FONTE  := "ZFATF035"                   // 17 | fonte que gerou o arquivo        | 10 Caracteres | C       | 10         |

        ZB2->(MsUnLock())

    EndIf

EndIf

Return lOk

/*/{Protheus.doc} GeraLote
    Gera o número do lote, que é um sequencial diário
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 06/04/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraLote()

Local cAliasNFZB1   := GetNextAlias()
Local dDataAtual    := Date()
Local cLote         := ""

BeginSql Alias cAliasNFZB1 // ALTERAR PARA ZB1
	SELECT 
		MAX(ZB1.ZB1_LOTE)    AS  LOTEZB1
	FROM %Table:ZB1% ZB1
	WHERE ZB1.%notDel%
		AND ZB1.ZB1_FILIAL 	= %xFilial:ZB1%
        AND ZB1.ZB1_DTLOTE 	= %Exp:dDataAtual%
EndSQL

If Empty(LOTEZB1)

    cLote := "00001"

Else

    cLote := PadL( cValToChar( Val(LOTEZB1) + 1 ) , 5 , "0" )

EndIf

Return cLote

/*

Exemplo de linha do arquivo de faturamento a ser enviado pela CAOA para a SAFRA:

164542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEÍCULOS LTDA         117032026000010000117110400000106723468000190GUIMA VEICULOS LTDA                     10006888825522603034713440001775500500068888214649514251603202600068888251CHERY          T17W5L4FPC708TRYGRB                                         95PBFK31DVB092961          2026202700001070693300001

\/ CRIAR TABELA/LISTA DE NOTAS FISCAIS ENVIADAS NO LOTE \/

<table>
  <thead>
    <tr>
      <th>Nome</th>
      <th>Idade</th>
      <th>Profissão</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td>Ana</td>
      <td>28</td>
      <td>Engenheira</td>
    </tr>
    <tr>
      <td>Bruno</td>
      <td>34</td>
      <td>Designer</td>
    </tr>
  </tbody>
  <tfoot>
    <tr>
      <td colspan="3">Total de registros: 2</td>
    </tr>
  </tfoot>
</table>

*/
