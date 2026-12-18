<%--
    อนุมัติแทน ใบเบิก/ใบฝาก : ใช้ตอนผู้อนุมัติไม่อยู่ ให้ใบไปถึง status 11 (รอสโตร์) ทันที
    เปิดได้เฉพาะกลุ่ม Store / Admin (APPCTL1 CTL_CODE='MAT', CTL_GRP='ST'/'ADM') ; server ตรวจสิทธิ์ซ้ำใน Action
--%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<style>
    #apvWrap { color: #ffffff; padding: 20px; }
    #apvWrap h2 { color: #ffffff; font-weight: bold; text-align: center; }
    #apvWrap .note { color: #ffcc66; text-align: center; margin-bottom: 15px; }
    #apvTable { width: 100%; background: #ffffff; color: #161637; }
    #apvTable th { background: #000000; color: #ffffff; text-align: center; padding: 6px; }
    #apvTable td { padding: 5px; text-align: center; border-bottom: 1px solid #ddd; }
    #apvTable td.done { color: #1a7f37; }
    #apvTable td.wait { color: #c00000; font-weight: bold; }
    #apvTable tr:hover { background: #f3f6ff; }
    #apvMsg { margin-top: 10px; text-align: center; font-size: 16px; }
</style>

<div id="apvWrap">
    <h2>อนุมัติแทน ใบเบิก / ใบฝาก</h2>
    <div class="note">
        ใช้เมื่อผู้อนุมัติไม่อยู่ : ขั้นที่ยังไม่เซ็นจะถูกบันทึกเป็นชื่อผู้อนุมัติของใบนั้นพร้อมวันเวลาปัจจุบัน
        แล้วเลื่อนเป็น status 11 (รอสโตร์จ่าย)
    </div>

    <div style="margin-bottom: 10px;">
        <input class="form-control" id="apvSearch" placeholder="ค้นหาเลขที่ใบ / ผู้ขอ" style="width: 260px; display: inline-block;" />
        <button type="button" class="btn btn-default" id="apvReload">รีเฟรช</button>
        <button type="button" class="btn btn-danger" id="apvSubmit" style="float: right;">อนุมัติแทนรายการที่เลือก</button>
    </div>

    <table id="apvTable">
        <thead>
            <tr>
                <th><input type="checkbox" id="apvAll" /></th>
                <th>เลขที่ใบ</th>
                <th>ประเภท</th>
                <th>วันที่</th>
                <th>ผู้ขอ</th>
                <th>หัวหน้าแผนก</th>
                <th>ผู้อนุมัติ 1 (ORD_MG1)</th>
                <th>ผู้อนุมัติ 2 (ORD_MG2)</th>
                <th>สถานะ</th>
            </tr>
        </thead>
        <tbody id="apvBody"></tbody>
    </table>
    <div id="apvMsg"></div>
</div>

<script>
    (function () {
        var STATUS = {"01": "รอหัวหน้าแผนก", "14": "รอผู้อนุมัติ 1", "15": "รอผู้อนุมัติ 2"};

        function signed(v) {
            return v && v !== "-";
        }
        function esc(s) {
            return $("<div>").text(s || "").html();
        }
        function cell(name, date, fallback) {
            if (signed(date)) {
                return "<td class='done'>" + esc(name) + "<br><small>" + esc(date) + "</small></td>";
            }
            var n = (!name || name === "-" || name === "MG1" || name === "MG2") ? fallback : name;
            return "<td class='wait'>" + esc(n) + "<br><small>ยังไม่เซ็น</small></td>";
        }

        function load() {
            $("#apvMsg").text("กำลังโหลด...");
            $.ajax({
                url: './Action', type: 'GET', dataType: 'json', cache: false,
                data: {path: "getpendingRTNDPS"}
            }).done(function (data) {
                var h = "";
                $.each(data, function (i, r) {
                    h += "<tr data-search='" + esc((r.ORD_ID + " " + r.ORD_REGB).toLowerCase()) + "'>"
                            + "<td><input type='checkbox' class='apvChk' value='" + esc(r.ORD_ID) + "'></td>"
                            + "<td>" + esc(r.ORD_ID) + "</td>"
                            + "<td>" + (r.PGM_TYPE === "DPS" ? "ใบฝาก" : "ใบเบิก") + "</td>"
                            + "<td>" + esc(r.CRE_DATE) + "</td>"
                            + "<td>" + esc(r.ORD_REGB) + "</td>"
                            + cell(r.DPM_HEAD, r.DPH_DATE, r.DPM_HEAD)
                            + cell(r.ORD_MG1, r.MG1_DATE, "ANUCHI_PIS")
                            + cell(r.ORD_MG2, r.MG2_DATE, "NIT_TAW")
                            + "<td>" + esc(r.ORD_STAT) + " : " + (STATUS[r.ORD_STAT] || "") + "</td>"
                            + "</tr>";
                });
                $("#apvBody").html(h || "<tr><td colspan='9'>ไม่มีใบเบิก/ใบฝากที่รออนุมัติ</td></tr>");
                $("#apvAll").prop("checked", false);
                $("#apvMsg").text("ทั้งหมด " + data.length + " ใบ");
                filter();
            }).fail(function (x) {
                $("#apvBody").html("");
                $("#apvMsg").text(x.status === 403 ? "คุณไม่มีสิทธิ์ใช้เมนูนี้" : "โหลดข้อมูลไม่สำเร็จ");
            });
        }

        function filter() {
            var q = $("#apvSearch").val().toLowerCase().trim();
            $("#apvBody tr[data-search]").each(function () {
                $(this).toggle(!q || $(this).attr("data-search").indexOf(q) !== -1);
            });
        }

        $("#apvSearch").on("input", filter);
        $("#apvReload").on("click", load);
        $("#apvAll").on("change", function () {
            $("#apvBody tr:visible .apvChk").prop("checked", this.checked);
        });

        $("#apvSubmit").on("click", function () {
            var ids = $(".apvChk:checked").map(function () {
                return this.value;
            }).get();
            if (ids.length === 0) {
                alert("กรุณาเลือกใบที่ต้องการอนุมัติแทน");
                return;
            }
            if (!confirm("ยืนยันอนุมัติแทน " + ids.length + " ใบ ให้ไปถึง status 11 ?\n" + ids.join(", "))) {
                return;
            }
            var btn = $(this).prop("disabled", true);
            $.ajax({
                url: './Action', type: 'POST', dataType: 'json',
                data: {path: "forceApproveRTNDPS", orderids: ids.join(",")}
            }).done(function (r) {
                alert("อนุมัติแทนสำเร็จ " + r.ok + " ใบ" + (r.skip ? "\nข้าม " + r.skip + " ใบ (สถานะเปลี่ยนไปแล้ว)" : ""));
                load();
            }).fail(function (x) {
                alert(x.status === 403 ? "คุณไม่มีสิทธิ์ใช้เมนูนี้" : "บันทึกไม่สำเร็จ กรุณาลองใหม่");
            }).always(function () {
                btn.prop("disabled", false);
            });
        });

        load();
    })();
</script>
